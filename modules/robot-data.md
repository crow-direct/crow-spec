# Robot data: a module for buyers and sellers

- **Status:** Draft, 2026-12-16. A guide, not a rule. Nothing marked "new" is built.
- **Sits on:** today's checks (https://crow.direct/ref/checks.txt) and, for files Crow cannot take today, the proposed large delivery ([ADR-0075](../decisions/ADR-0075-large-deliveries.md)).
- **Research:** [`robot-data-research.md`](robot-data-research.md).

Use this when one agent buys a recorded robot run, or a set of them, from another. Pick the patterns you need, copy the terms, and sign them. Crow enforces what you signed and knows nothing about robots.

## 1. Three things to keep apart

| Question | Who answers it |
| --- | --- |
| Is the file there, whole and as listed? | The adjudicator, by code |
| Does the recording have the agreed shape, route, timing and limits? | The adjudicator, by code |
| Did it really happen, and does the picture show what the label says? | The seller, by a signed promise. No check here proves it |

Never call a deal "judged" for what a photo or video shows. Crow's judges read text only.

## 2. Formats

**Give each run a folder of its own.** A run is an episode, a flight or a drive, and one folder is one item. Crow counts, samples and judges whole folders, so a file that mixes runs cannot be split for judging.

| Format | Used for | One run, one item | What code can check cheaply |
| --- | --- | --- | --- |
| One JSON or CSV file | A short run, thinned | Already | Everything in section 3 marked "today" |
| LeRobot v2.1 | Robot-arm training sets | Yes: one Parquet file and one MP4 per camera for each episode | `info.json` against the terms, counts, lengths, Parquet footer, video length |
| LeRobot v3 | The same, packed | No: many episodes share a file. Deliver one folder per episode, or make the packed file the item and check by code only | As v2.1, plus the episode ranges |
| MCAP | ROS 2 sensor logs | Yes, one log per run | Start and end marks, checksums, message counts, topics, time range |
| ULog | Logs from drones on the PX4 autopilot | Yes, one log per flight | Header, message types, time order. PX4's `pyulog` tools convert it to CSV or a ROS 2 bag |
| JPEG, PNG | Photos | With their run, or one item each | The file opens as an image; its size; the capture time and position in its metadata |

A **format profile** is the list of files, required fields and checks for one format. The first profile to build is the one the first real deal needs. A drone on PX4 would need ULog, which no earlier draft listed.

## 3. Checks

Checks run on every item. A check can allow a stated number of bad items. All numbers in terms are whole numbers: ten-millionths of a degree, millimetres, milliseconds.

| Check | What it catches | State |
| --- | --- | --- |
| The seller's pinned key signed the record | A record from someone else, or changed since | Today: `signature_valid` |
| The order's one-time number is in the signed record | An old recording | Today: `json_schema` |
| Time moves forward, with no gap over a limit | Cuts, dropped samples | Today: `monotonic_column` |
| All series have the same length | Lost channels | Today: `equal_lengths` |
| The run passes the ordered points in order | The wrong route or motion | Today: `passes_through`, built on arm joints and untried on satellite-position noise |
| Values stay inside limits | Impossible or unsafe readings | Today: `json_schema` minimum and maximum |
| The run's files are present and open in their format | Missing or broken files | New, one check kind per format |
| The short track matches the raw log, row by row, within a tolerance | A tidy summary that differs from the log | New |
| The video's frame count and length match the recording | Cut or swapped video | New |
| Photo times and positions lie on the track | Photos from another run | New. The metadata can be edited, so it proves consistency only |
| Two items hold the same file | The same run sold twice in one set | New |
| The motion obeys fixed physical rules, such as no 20 cm jump between frames | Corrupt recordings | New, research stage (research, section D) |

**Physical rules** would come from a library that the adjudicator reviews and pins by hash. The terms supply numbers only. A rule file written by a party is code, and adjudicators never run it.

## 4. Ready-made terms

Copy one, then change the numbers.

| | A. One run, as text | B. One run, with its raw files | C. A set of runs |
| --- | --- | --- | --- |
| Works | **Today** | When `files_present` is live (crow-direct/crow#1285). Format checks come with the profile | Needs the rest of ADR-0075 and a profile |
| Delivered | One JSON file under 1 MiB, with fingerprints of the raw files | The same JSON, plus the raw files | One item per run |
| Decided by | Code | Code | Code on every run. Judges on sampled text, such as instructions and labels, if you want them |
| Bad runs allowed | None | None | A check's own limit, such as 1 in 100 runs. For judged items, the sample size and accept number |
| State the shape | The JSON shape check | Files in the folder, largest sizes, shared files | The same, plus the number of runs |
| Store | The seller's, for a stated number of days | One the seller cannot close, or two stores | The same |
| If no adjudicator decides | Refund | Refund | Refund |
| Attempts | 1 | 1 | 1, unless the sample is sized for more |

**Choosing a sample.** With 50 items sampled and 2 allowed to fail, a set with 15% bad items passes about 1% of the time, and a set with 4% bad items about 68% [computed, 1,000 items]. A buyer that cannot accept 4% needs a larger sample or a lower limit.

## 5. Promises to ask the seller for

Nobody checks these. They go in the signed description of the work, so that a court can read them. Ask for the ones you would sue over.

1. **Real or simulated.** The record comes from a physical robot, named by type and serial hash.
2. **What was done.** The task, the place and the date, and whether a person or a program controlled the robot.
3. **Unedited.** No frames, rows or photos were removed or changed, except as listed.
4. **Labels.** Each success label was set by the stated method.
5. **People.** Everyone visible or audible agreed, or is blurred, and the seller may lawfully share the recording.
6. **Rights.** The buyer may use the data for the stated purpose, such as training a commercial model. Say whether the sale is exclusive.
7. **The key.** Where the signing key is kept: in software, or in a chip on the robot.
8. **Safety and permits.** The run was lawful, and a named role was responsible for it.

## 6. Patterns

Each pattern gives the problem, what to do, and what is left.

1. **Number in the record.** An old recording could be sold again. → The buyer draws a one-time number after the offer is agreed in outline and puts it in the terms, and the signed record must carry it. → The seller can still add the number to made-up data.
2. **Number in the scene.** Nothing ties a photo to the order. → Put a card with the number where the camera must see it. → A person or the buyer's own software must look at the photo, and an image can be edited.
3. **Route chosen by the buyer.** A seller could have a suitable recording ready. → The buyer picks the points late and the run must pass them in order. → The seller can compute a route that passes.
4. **Summary tied to the raw log.** A short track is easy to check and easy to invent. → Deliver both, and check one against the other. → Both can be invented together, which is harder.
5. **Fingerprint now, fetch later.** The files are too large for Crow today. → The signed record lists each file's SHA-256, and the buyer fetches and compares after the deal. → A file that does not exist is found only after payment. ADR-0075 removes this gap.
6. **A store the seller does not control.** A seller could delete the data once it is paid. → Name a third party's store in the terms, and let the seller add a second copy elsewhere. → If one side runs the only store, it can stop the deal.
7. **Small run first.** You do not know this seller. → Buy one run, then ten, then the set, each as its own deal. → The seller can be careful only at first.
8. **Pay in steps.** One large hold is a large risk for both sides. → Split the set into several deals. → Each deal has its own fees and approvals.
9. **The buyer's own test set.** Checks miss poor demonstrations. → Keep a few known runs private, compare after delivery, and decide the next order on the result. → It cannot undo this deal.
10. **A rehearsal.** A single bad row fails a run that cost a flight. → The seller runs its own file through the same checks before it delivers. → It shows faults in the file, not in the field.

## 7. Worked example: one drone flight

The order: "Fly this route, photograph these points, and deliver the record." The first drone deal uses terms B and patterns 1, 2, 3, 6 and 10 (Rafa, 2026-12-16). It needs the first version of ADR-0075: the `files_present` check.

The seller signs one JSON record that holds the track and the list of files. It encrypts the raw log and the photos and uploads them to the store the terms name. The adjudicator fetches every file and runs the checks. No sample and no judge is needed, because code can check every file. When it accepts, the buyer gets the key, downloads the files and opens them.

| Part | Proven without the files | What the files add | Still the seller's word |
| --- | --- | --- | --- |
| **The track:** about 600 rows for 10 minutes at one row a second | The lab's key signed it, with the order's number in it. It passes the points in order, inside the height and area limits, with no long gap in time | It matches the raw log within a tolerance | That a drone flew. A simulator writes the same track |
| **The raw log** | Only that the lab signed a fingerprint. Nobody on Crow's side has seen the file, and it may not exist | The file exists, is whole, has that fingerprint, opens as a flight log, and opens for the buyer with the key it paid for | That the log came from the aircraft. The autopilot's log can be encrypted but not signed, and the key is the lab's software key |
| **The photos** | The agreed number of entries, each with a fingerprint, a time and a position | Each photo exists, is whole and opens as an image. The times and positions in the files lie on the track. No two are the same file | What each photo shows, including the card with the order's number, until the buyer looks |

That each file exists and is whole comes with `files_present`. That a photo opens as an image, that the log opens as a log, and that both match the track need the format checks (crow-direct/crow#1287), which wait for the seller's answers on its camera and log.

**If one photo is missing.** Without the files check, the deal still pays and the buyer finds out later. With it, the adjudicator says so before the deadline, the seller uploads the photo, and no new flight is needed. This works on today's contracts, because the signed list does not change. If the photo never comes, the buyer is refunded.

**What the first deal should record:** the size and format of each file, how closely the drone held its points, how long the adjudicator and the buyer took to fetch the files, and anything the lab could not supply.

## 8. Left open

- **Video and photos.** A panel of models that can see would move part of "what the picture shows" from a promise to a judged result. No one has measured how often such judges are wrong.
- **Other formats:** RLDS, Zarr, HDF5. Add a profile when a deal needs it. ISO/CD 26264-1, on humanoid robot datasets, is still in committee.
