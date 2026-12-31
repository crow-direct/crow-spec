#!/usr/bin/env bash
# Check the laws of every protocol in this repository.
#
# Each protocol has a folder formal/<name>/ with one TLA+ model, <Name>.tla, and one Lean file, <Name>.lean.
#
# TLC, the TLA+ model checker, explores every order of steps of the model:
#   <name>/*.cfg          the protocol as written, under several sets of terms. TLC must find no violation.
#   <name>/broken/*.cfg   one law broken on purpose. TLC must find the laws its "\* expect:" line names broken,
#                         and every other law still true: each law's test is shown to bite, and to bite alone.
#   <name>/reach/*.cfg    "this never happens", for a thing that must happen. TLC must find it false, so no
#                         law holds only because nothing happens.
# Lean checks the proofs in <Name>.lean: the laws about one call, for every input.
#
# Exits 0 iff every config meets its expectation and every Lean file checks.
#
# Usage: formal/check.sh [name-filter]
#   formal/check.sh            everything
#   formal/check.sh vault      one protocol
#   formal/check.sh broken/    every broken version
#   formal/check.sh lean       the Lean files alone
#
# Tools. TLC comes from tla2tools.jar (pinned release, sha256-checked) and needs Java 11 or later. If no working
# java is on PATH, a pinned Eclipse Temurin JRE is fetched from its official GitHub release. Both go into
# formal/.tools/ (gitignored); nothing is installed system-wide. Lean is not fetched: with `lean` on PATH (install
# it with elan; formal/lean-toolchain pins the version) the Lean files are checked, and without it they are
# reported as skipped. Set REQUIRE_LEAN=1 to make a missing Lean a failure.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
tools="$here/.tools"
logs="$here/.logs"
filter="${1:-}"

TLA_VERSION="v1.7.4"
TLA_SHA256="936a262061c914694dfd669a543be24573c45d5aa0ff20a8b96b23d01e050e88"
JRE_TAG="jdk-21.0.13+9"
JRE_TAG_URL="jdk-21.0.13%2B9"

sha256() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi
}

fetch() { # url dest sha
  local tmp="$2.part"
  curl -sSLf --retry 3 -o "$tmp" "$1"
  local got
  got="$(sha256 "$tmp")"
  if [ "$got" != "$3" ]; then
    rm -f "$tmp"
    echo "checksum mismatch for $1: got $got, want $3" >&2
    exit 2
  fi
  mv "$tmp" "$2"
}

mkdir -p "$tools" "$logs"

JAVA=""
jar="$tools/tla2tools-$TLA_VERSION.jar"
tlc_ready() {
  [ -n "$JAVA" ] && return 0
  if [ ! -f "$jar" ]; then
    echo "fetching tla2tools.jar $TLA_VERSION"
    fetch "https://github.com/tlaplus/tlaplus/releases/download/$TLA_VERSION/tla2tools.jar" "$jar" "$TLA_SHA256"
  fi
  if [ -n "${JAVA_HOME:-}" ] && "$JAVA_HOME/bin/java" -version >/dev/null 2>&1; then
    JAVA="$JAVA_HOME/bin/java"
  elif command -v java >/dev/null 2>&1 && java -version >/dev/null 2>&1; then
    JAVA="java"
  else
    local jre_os jre_arch jre_sha
    case "$(uname -s)-$(uname -m)" in
      Darwin-arm64) jre_os=mac; jre_arch=aarch64; jre_sha=225bab0a09491ef06835488cd942f5d2befa9a0410a2484f0c8bbcf7506ec09a ;;
      Darwin-x86_64) jre_os=mac; jre_arch=x64; jre_sha=c909674b1c10c261b9a3fb7e9c0efebd303e33f88a4fe84be7135b5e2d711f89 ;;
      Linux-x86_64) jre_os=linux; jre_arch=x64; jre_sha=a535a1df9c6284d9618872984e026ae0352d1f7e9e0605425c0e6114f47351dd ;;
      Linux-aarch64) jre_os=linux; jre_arch=aarch64; jre_sha=b1734db7ade49c3f6acc6ae06233b8c2dd90e3e2f00f67000ae1c972aaa64d8c ;;
      *) echo "no java on PATH and no pinned JRE for $(uname -s)-$(uname -m); install Java 11+ and retry" >&2; exit 2 ;;
    esac
    local jre_dir="$tools/jre-$JRE_TAG-$jre_os-$jre_arch"
    if [ ! -d "$jre_dir" ]; then
      local file="OpenJDK21U-jre_${jre_arch}_${jre_os}_hotspot_${JRE_TAG#jdk-}.tar.gz"
      file="${file/+/_}"
      echo "fetching Temurin JRE $JRE_TAG ($jre_os/$jre_arch)"
      fetch "https://github.com/adoptium/temurin21-binaries/releases/download/$JRE_TAG_URL/$file" "$tools/$file" "$jre_sha"
      mkdir -p "$jre_dir.part"
      tar -xzf "$tools/$file" -C "$jre_dir.part"
      rm -f "$tools/$file"
      mv "$jre_dir.part" "$jre_dir"
    fi
    JAVA="$(find -L "$jre_dir" -type f -path '*/bin/java' | head -n 1)"
  fi
}

failures=0
ran=0
skipped=0
printf '%-44s %-8s %10s %6s  %s\n' check result distinct wall found

# What TLC reported as violated, as a sorted list of names. A liveness property has no name in TLC's report: "liveness".
violated() { # log
  { sed -n -E 's/.*(Invariant|Action property) ([A-Za-z0-9_]+) is violated.*/\2/p' "$1"
    if grep -q 'Temporal properties were violated' "$1"; then echo liveness; fi
  } | sort -u | tr '\n' ' ' | sed 's/ $//'
}

tlc() { # spec cfg log
  local meta="$logs/states/$(basename "$3")" rc=0
  rm -rf "$meta"
  "$JAVA" -XX:+UseSerialGC -Xmx1g -cp "$jar" tlc2.TLC -workers 1 -cleanup -metadir "$meta" -config "$2" "$1" >"$3" 2>&1 || rc=$?
  rm -rf "$meta"
  return "$rc"
}

# A config lists its formulas on two single lines: "INVARIANTS a b c" and "PROPERTIES d e".
#   pass   one run with every formula: TLC finds no violation.
#   bites  the "\* expect:" line names the formulas that must break. One run for each of them alone: TLC reports
#          a violation. One run with every other formula: TLC finds none. TLC reports only the first formula that a
#          state breaks, so the formulas are run apart.
run() { # name spec cfg mode(pass|bites)
  local name="$1" spec="$2" cfg="$3" mode="$4"
  case "$name" in *"$filter"*) ;; *) return 0 ;; esac
  tlc_ready
  ran=$((ran + 1))
  local log="$logs/${name//\//-}.log" start end result found="" distinct
  start="$(date +%s)"
  if [ "$mode" = pass ]; then
    result=FAIL
    if tlc "$spec" "$cfg" "$log" && grep -q 'Model checking completed. No error has been found.' "$log"; then result=pass; fi
    if [ "$result" = FAIL ]; then found="$(violated "$log")"; fi
  else
    local gen inv prop expect base rest_inv="" rest_prop="" n e kind
    gen="$(dirname "$spec")/.gen"
    mkdir -p "$gen"
    inv="$(sed -n 's/^INVARIANTS //p' "$cfg" | head -n 1)"
    prop="$(sed -n 's/^PROPERTIES //p' "$cfg" | head -n 1)"
    expect="$(sed -n 's/^\\\* expect: //p' "$cfg" | head -n 1)"
    base="$(grep -v -E '^(INVARIANTS|PROPERTIES) ' "$cfg")"
    result=bites
    [ -n "$expect" ] || result=NOEXPECT
    for n in $inv; do case " $expect " in *" $n "*) ;; *) rest_inv="$rest_inv $n" ;; esac; done
    for n in $prop; do case " $expect " in *" $n "*) ;; *) rest_prop="$rest_prop $n" ;; esac; done
    for e in $expect; do
      kind=""
      case " $inv " in *" $e "*) kind=INVARIANTS ;; esac
      case " $prop " in *" $e "*) kind=PROPERTIES ;; esac
      if [ -z "$kind" ]; then result=MISSED; found="$found $e(not listed)"; continue; fi
      printf '%s\n%s %s\n' "$base" "$kind" "$e" >"$gen/one.cfg"
      tlc "$spec" "$gen/one.cfg" "$log" || true
      if grep -q -E 'is violated|Temporal properties were violated' "$log"; then found="$found $e"
      else result=MISSED; found="$found $e(holds)"; fi
    done
    if [ -n "$rest_inv$rest_prop" ]; then
      { printf '%s\n' "$base"
        if [ -n "$rest_inv" ]; then echo "INVARIANTS$rest_inv"; fi
        if [ -n "$rest_prop" ]; then echo "PROPERTIES$rest_prop"; fi
      } >"$gen/rest.cfg"
      tlc "$spec" "$gen/rest.cfg" "$log.rest" || true
      if ! grep -q 'Model checking completed. No error has been found.' "$log.rest"; then
        result=MISSED; found="$found; also breaks: $(violated "$log.rest")"
      fi
      log="$log.rest"
    fi
    found="${found# }"
  fi
  end="$(date +%s)"
  distinct="$(sed -n 's/.* \([0-9][0-9]*\) distinct states found.*/\1/p' "$log" | tail -n 1)"
  printf '%-44s %-8s %10s %5ss  %s\n' "$name" "$result" "${distinct:--}" "$((end - start))" "$found"
  if [ "$result" != "$mode" ]; then
    failures=$((failures + 1))
    echo "  see $logs/${name//\//-}.log" >&2
  fi
}

for dir in "$here"/*/; do
  dir="${dir%/}"
  proto="$(basename "$dir")"
  spec="$(find "$dir" -maxdepth 1 -name '*.tla' | head -n 1)"
  [ -n "$spec" ] || continue
  for cfg in "$dir"/*.cfg; do [ -e "$cfg" ] && run "$proto/$(basename "$cfg" .cfg)" "$spec" "$cfg" pass; done
  for cfg in "$dir"/broken/*.cfg "$dir"/reach/*.cfg; do
    [ -e "$cfg" ] && run "$proto/$(basename "$(dirname "$cfg")")/$(basename "$cfg" .cfg)" "$spec" "$cfg" bites
  done
done

for file in "$here"/*/*.lean; do
  [ -e "$file" ] || continue
  name="lean/$(basename "$(dirname "$file")")"
  case "$name" in *"$filter"*) ;; *) continue ;; esac
  if ! command -v lean >/dev/null 2>&1; then
    skipped=$((skipped + 1))
    printf '%-44s %-8s\n' "$name" skipped
    continue
  fi
  ran=$((ran + 1))
  log="$logs/${name//\//-}.log"
  start="$(date +%s)"
  rc=0
  (cd "$here" && lean "$file") >"$log" 2>&1 || rc=$?
  end="$(date +%s)"
  # A proof Lean did not accept is an error; a "sorry" is a warning, and counts as a failure here too.
  if [ "$rc" = 0 ] && ! grep -q -E "error|declaration uses 'sorry'" "$log"; then result=pass; else result=FAIL; fi
  printf '%-44s %-8s %10s %5ss\n' "$name" "$result" - "$((end - start))"
  if [ "$result" != pass ]; then
    failures=$((failures + 1))
    echo "  see $log" >&2
  fi
done

if [ "$skipped" -ne 0 ]; then
  echo "formal: $skipped Lean file(s) skipped: no lean on PATH (install it with elan; formal/lean-toolchain pins the version)" >&2
  if [ "${REQUIRE_LEAN:-0}" = 1 ]; then failures=$((failures + skipped)); fi
fi
if [ "$ran" -eq 0 ] && [ "$skipped" -eq 0 ]; then
  echo "formal: nothing matches \"$filter\"" >&2
  exit 1
fi
if [ "$failures" -ne 0 ]; then
  echo "formal: $failures check(s) did not meet expectations" >&2
  exit 1
fi
echo "formal: all $ran check(s) met expectations"
