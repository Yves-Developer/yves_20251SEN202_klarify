# Phase V – Window-Function Analyses

**Name:** MUGISHA Yves · **Student ID:** 20251SEN202 · **Group:** Friday Group D · **Project:** Klarify

Each script answers one business question. Analysis 03 uses only the real dataset; the others also use the generated review data (see the test-data note in the data dictionary).

| # | Script | Question | Window function |
|---|---|---|---|
| 01 | `01_reviewer_workload.sql` | Which reviewers do the most work, and how often do they reject? | `RANK`, `RATIO_TO_REPORT` |
| 02 | `02_approval_progress.sql` | How does the share of approved clips grow across the sessions? | Running `SUM` |
| 03 | `03_missing_sentences.sql` | Which sentence numbers are missing in each session? | `LAG` with `PARTITION BY` |
| 04 | `04_contributor_quality.sql` | Which contributors have the highest approval rate? | `DENSE_RANK`, `NTILE` |
| 05 | `05_daily_corrections.sql` | How many corrections are made each day, compared with the day before? | `LAG`, running `SUM` |

## Results and Decisions

**01. Reviewer workload.** The work is shared evenly: each of the five reviewers holds about 20% of the 742 reviews, and each rejects about 14%. `RANK` gives four reviewers the same rank 2 because they have the same count. *Decision:* no reviewer needs to be relieved. If one reviewer's share rises well above 20%, an admin should send new versions to the others.

**02. Approval progress.** The running total reaches 265 approved clips after session 20, which is only 6.64% of the 3,992 clips. *Decision:* the verified dataset is still small. The admin should assign more pending clips (with `prc_assign_pending_clips`) before the dataset is exported for training.

**03. Missing sentences.** `LAG` compares each clip with the previous clip of the same session. The dataset has 66 gaps and 86 missing sentence numbers in 18 of the 20 sessions. Session 13 has the most (16). *Decision:* these gaps come from the raw data, not from the load. The project owner should ask the data source whether the missing recordings exist or were removed on purpose.

**04. Contributor quality.** Approval rates range from 68.2% (contrib05) to 45.7% (contrib03). `DENSE_RANK` gives contrib04 and contrib06 the same rank because both have 51.5%. `NTILE(4)` splits the seven contributors into quartiles. *Decision:* contributors in quartile 1 can mentor others; contributors in quartile 4 should receive feedback or training before they get more clips.

**05. Daily corrections.** Between 1 and 14 December, the team makes 31–37 corrections per day, and `LAG` shows small daily changes (–4 to +11). The drop on 15–16 December is the end of the generated data, not a real slowdown. *Decision:* about 34 corrections per day is the normal pace. A day well below this number tells the admin to check whether contributors are blocked.
