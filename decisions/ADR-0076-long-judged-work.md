# ADR-0076: Work too long for the judges keeps its limit, and fails before it is judged

- **Status:** Proposed, 2026-12-16 (D145). Rafa decides. Nothing is built.
- **Task:** crow-direct/crow#1102.

## The problem

One judge reads at most 100,000 characters. Longer text, Markdown or JSON is cut to a sample, the primary escalates, and the next adjudicator rejects. **So longer judged work ends in a refund, however good it is** [measured: crow `packages/judgment/src/prompt.ts` and `aggregate.ts`]. CSV is the exception: its rows are drawn at random and it can pass. Work decided by code alone is not affected, up to 1 MiB. Since 2026-12-10 the seller's tool warns before delivery (crow-direct/crow#1117). Nothing stops the delivery.

There is one measured case: a pilot seller's report, where the findings that count are about 310,000 characters [measured, crow#1102].

## Three options

| | Judge it in parts | Agree a shorter version for the judges | Keep the limit |
| --- | --- | --- | --- |
| **How** | Cut the work into parts of 100,000 characters. Each part gets its own panel, and all must pass | The terms name the fields judges read. A fixed rule copies them from the delivered work. Code checks still read everything | Judged work has at most 100,000 characters. A longer delivery fails a code check, before any judge |
| **Cost to run** | Three calls for each part: 12 for the 310,000-character case, where a short delivery takes 3 [computed] | Three calls, as now | None. A longer delivery uses no calls |
| **Cost to build** | New counting rules, record fields and a red team | Built and tested in crow-direct/crow#1103, about 300 lines for the rule itself. It needs a red team and a new terms field | One small check, added to terms that use judges |
| **A dishonest seller** | Puts a claim in one part and its contradiction in another, where no judge sees both | Keeps the named fields clean and puts the bad work outside them. The judges never see it | Gains nothing. It can only lose its own payment |
| **An honest seller** | Can be paid for long work, but each part is one more chance of a wrong "no". At a 5% error a part, four parts wrongly fail 19% of the time [computed; the judges' real error rate is not measured] | Is paid for long work at today's price. Must agree the fields before it starts | Hears at once, and can shorten the work before the deadline on contracts that allow a fix. Cannot sell long work as judged |

## Recommendation: keep the limit

Make the limit part of the deal. Terms that use judges carry a check on length, so that work over the limit is a fault the seller can fix, not a verdict and a surprise refund. The live 0.8 contracts take one delivery, so there the seller's tool should refuse to send it. The 0.9 contracts allow the fix.

- **Why not the others now.** There is one case, and that seller can sell the same report on code checks. Parts would multiply an error rate nobody has measured.
- **What to build next.** On a second real case, build the shorter version first: it costs no extra calls and its code exists. The buyer must pick the fields, and the terms must say in plain words that judges read only those.
- **What it costs.** Until then, nobody can buy long work that needs a judge, unless it is split into several deals.
- **Not the same as ADR-0075.** Sampling there covers many separate items, each short enough to read whole. One long argument is not a set of items.

**Litmus tests.** Neutrality and the hold are untouched. Defended judgment is stronger: no verdict rests on part of the work.

**Overrule by:** choosing another column. ADR-0075 does not depend on the choice.
