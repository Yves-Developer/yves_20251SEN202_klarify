# Klarify: Kinyarwanda TTS Dataset Review and Verification Platform

| | |
|---|---|
| **Student** | MUGISHA Yves |
| **Student ID** | 20251SEN202 |
| **Course** | INSY 8311 – Database Development with PL/SQL |
| **Instructor** | Eric Maniraguha |
| **Institution** | Adventist University of Central Africa (AUCA) |

## Problem Statement
Text-to-speech (TTS) systems require large amounts of accurately transcribed audio. For Kinyarwanda, such data is scarce, and existing datasets contain spelling, punctuation and transcription errors. These errors reduce the quality of TTS models, and no structured process exists to correct and verify the data.

## Proposed Solution
Klarify is a platform built on an Oracle database. Native speakers listen to audio clips and correct the matching Kinyarwanda transcripts, and peer reviewers verify each correction. PL/SQL procedures, triggers and auditing enforce the review rules. The result is a verified dataset ready for TTS model training.

## Objectives
**Main objective:** To develop an Oracle PL/SQL platform that produces a verified Kinyarwanda TTS dataset.

**Specific objectives:**
1. To design a normalized (3NF) database for audio clips, transcripts, reviews and flags.
2. To implement PL/SQL procedures, functions and packages for transcript correction, review and export.
3. To enforce review rules with triggers and record every change in an audit log.
4. To develop a web interface, connected to the database, for contributors and reviewers.

## Data Source
| | |
|---|---|
| **Dataset** | [mbazaNLP/kinyarwanda-tts-dataset](https://huggingface.co/datasets/mbazaNLP/kinyarwanda-tts-dataset) |
| **Size** | 3,992 audio clips with transcripts |
| **Licence** | CC BY 4.0 |
| **Access** | Public; requires a free Hugging Face account and acceptance of the terms |

Audio files are not stored in this repository because of their size and access terms.

## Innovation
**Type:** User interface (custom web application)

A Next.js web application connects to the Oracle database through `node-oracledb`. Contributors play audio clips and correct transcripts, and reviewers approve or reject them. Each action calls a PL/SQL procedure, so all business rules remain in the database. A dashboard shows review progress and common error types.

## Planned Tables
| Table | Purpose |
|---|---|
| `USERS` | Contributors and reviewers |
| `CLIPS` | Audio clip details and status |
| `TRANSCRIPTS` | Current transcript of each clip |
| `TRANSCRIPT_VERSIONS` | History of all transcript edits |
| `REVIEWS` | Reviewer decisions |
| `FLAGS` | Reports of poor audio or text |
| `ERROR_TYPES` | Categories of errors (spelling, punctuation, mismatch, noise) |
| `AUDIT_LOG` | Record of all changes and denied actions |

## Planned PL/SQL Features
| Feature | Where it is used |
|---|---|
| **Procedures** | `submit_correction` saves a new transcript version; `review_clip` records a reviewer decision. |
| **Functions** | `get_approval_count` returns the number of approvals for a version; `normalize_text` corrects spacing and punctuation. |
| **Cursors** | Process pending clips for reviewer assignment and dataset export. |
| **Package** | `pkg_klarify` groups the correction, review and export logic. |
| **Triggers** | Approve a clip after two reviewers agree; prevent users from reviewing their own work; write every change to `AUDIT_LOG`. |
| **Exceptions** | Handle self-review, edits to approved clips and invalid status changes. |

## Phase I – Business Process Modeling
**Selected process: Transcript Review and Verification.** This process turns raw Kinyarwanda audio clips and their transcripts into a verified dataset for TTS training. A contributor corrects each transcript, two peer reviewers must approve it, and the Oracle database records every step. Unusable clips are flagged and either returned to the queue or archived.

| | |
|---|---|
| **Modeling tool** | diagrams.net (draw.io) |
| **Notation** | BPMN with swimlanes |
| **Published diagram** | [View diagram](https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&highlight=0000ff&edit=_blank&layers=1&nav=1&title=Klarify_Phase%20I_Business_Process.drawio&dark=auto#Uhttps%3A%2F%2Fdrive.google.com%2Fuc%3Fid%3D1KrMvxsCjUMIlmRRoZo_3l2iIdk5_ytnb%26export%3Ddownload) |
| **Diagram (PDF)** | [business_process_diagram.pdf](docs/business_process/business_process_diagram.pdf) |
| **Explanation** | [business_process_explanation.pdf](docs/business_process/business_process_explanation.pdf) |

### Actors and Responsibilities
| Actor | Responsibility |
|---|---|
| **Admin** | Imports the dataset, reviews flagged clips and decides whether to keep or archive them. |
| **Contributor** | Listens to each clip, flags unusable audio and corrects the transcript. |
| **Peer Reviewer** | Compares the audio with the corrected transcript and approves or rejects it. |
| **System (Oracle DB)** | Stores all data and runs the PL/SQL procedures and triggers that enforce the review rules. |

### Data Activities
| Activity | Type | Data created or used |
|---|---|---|
| Save clips as PENDING | Create | New rows in `CLIPS` and `TRANSCRIPTS` |
| Listen to audio and read transcript | Retrieve | Clip audio and current transcript |
| Flag clip | Create | New row in `FLAGS` with reason and error type |
| Review flagged clip | Retrieve | Flag details and clip |
| Send clip back to queue | Update | Clip status returns to `PENDING` |
| Archive clip | Delete / Archive | Clip status set to `ARCHIVED`; history is kept |
| Save new version (`submit_correction`) | Create, Update | New row in `TRANSCRIPT_VERSIONS`; `TRANSCRIPTS` updated; `AUDIT_LOG` entry |
| Review audio vs transcript | Retrieve | Clip and corrected transcript |
| Reject with comment | Create | New row in `REVIEWS` (rejected) |
| Save approval (`review_clip`) | Create | New row in `REVIEWS` (approved) |
| Mark clip APPROVED | Update | Clip status set to `APPROVED` |
| Export verified dataset | Retrieve | All approved clips and transcripts |

## Phase II – Data Sourcing, Normalization and Logical Design
In this phase, the raw dataset is organised into relational tables in Third Normal Form (3NF). The result is the logical design that will be built in Oracle in Phase IV.

### Raw Data
| | |
|---|---|
| **File** | [`data/raw/tts-dataset.csv`](data/raw/tts-dataset.csv), kept exactly as downloaded |
| **Records** | 3,992 (one Kinyarwanda sentence and its clip code per record) |
| **Format** | Plain text, no header row, values separated by a space |
| **Licence** | CC BY 4.0 |
| **Collected** | 25 November 2026 |
| **Description** | [Dataset card](data/dataset_card.md) |

The 3,992 audio files (about 2.1 GB) are not stored in this repository because of their size. The database stores only each clip's file name.

### Data Quality
The quality check counts problems but does not fix them; cleaning takes place in Phase IV. The main results are:
- **0** clip codes match their audio file name without conversion (`TTS_10_175` vs `TTS 10_175.wav`).
- **73** sentences appear in two different clips, so the text cannot be used as a key.
- **86** sentence numbers are missing within the recording sessions.
- **28** records contain double spaces, and no record has capital letters or final punctuation.

### Normalization
| Form | Change made |
|---|---|
| **UNF** | One wide row per clip; the dataset details repeat on all 3,992 rows. |
| **1NF** | The clip code is split into a session number and a sentence number, so each column holds one value. |
| **2NF** | Speaker and source details depend only on the session, so they move to `RECORDING_SESSIONS`. |
| **3NF** | Licence and language depend on the source, and gender depends on the speaker, so they move to `DATASET_SOURCES` and `SPEAKERS`. |

Each step is shown with real rows in [normalization.md](docs/design/normalization.md), together with the field mapping and the Phase IV cleaning checklist.

### Logical Design
The final design has **11 related tables**: the 8 tables planned in the proposal and 3 new tables found through normalization.

| Group | Tables |
|---|---|
| From the raw data | `DATASET_SOURCES`, `SPEAKERS`, `RECORDING_SESSIONS`, `CLIPS`, `TRANSCRIPTS` |
| From the business process | `USERS`, `TRANSCRIPT_VERSIONS`, `REVIEWS`, `FLAGS`, `ERROR_TYPES`, `AUDIT_LOG` |

`REVIEWS` and `FLAGS` are junction tables that resolve many-to-many relationships between users and the data they work on.

| Document | Content |
|---|---|
| [Dataset card](data/dataset_card.md) | Source, licence, format, size and quality report |
| [Normalization](docs/design/normalization.md) | UNF → 3NF with real rows, field mapping and record trace |
| [ERD](docs/design/erd.png) | Logical ERD in crow's-foot notation |
| [Data dictionary](docs/design/data_dictionary.md) | Every table and column, with keys and constraints |

## Phase III – Database (PDB) Creation
In this phase, an Oracle pluggable database (PDB) is created to hold the Klarify project. The work was done on a local Oracle Database 21c Express Edition running in Docker.

### Database Configuration
| | |
|---|---|
| **PDB name** | `fri_d_20251sen202_yves_klfy_db` (Friday Group D; the project name is shortened to stay within 30 characters) |
| **Admin user** | `yves_admin`, granted the `DBA` role |
| **Default tablespace** | `klarify_data` |
| **Temporary tablespace** | `klarify_temp` |
| **EM Express** | `https://localhost:5502/em` |
| **Archive log mode** | `ARCHIVELOG` (enabled on the local installation only) |

### Tablespaces
| Tablespace | Type | Initial size | Autoextend | Maximum size |
|---|---|---|---|---|
| `klarify_data` | Permanent (data) | 100 MB | On, 10 MB | 1 GB |
| `klarify_idx` | Permanent (indexes) | 50 MB | On, 10 MB | 500 MB |
| `klarify_temp` | Temporary | 50 MB | On, 10 MB | 500 MB |

The admin user has an unlimited quota on `klarify_data` and `klarify_idx`.

### Archive Logging
Archive logging is a container (CDB) setting, not a PDB setting. All PDBs share the same redo logs and control file, so the archive log mode applies to the whole CDB. It can only be changed by a SYSDBA user in the root container, and the change requires a restart of the whole CDB.

### Scripts
The scripts are in [`database/setup/`](database/setup/) and are run in order.

| Script | Purpose | Run as |
|---|---|---|
| [`01_create_pdb.sql`](database/setup/01_create_pdb.sql) | Creates, opens and saves the state of the PDB | `SYS AS SYSDBA` |
| [`02_create_user.sql`](database/setup/02_create_user.sql) | Grants the `DBA` role to the admin user and sets the EM Express port | `SYS AS SYSDBA` |
| [`03_tablespaces.sql`](database/setup/03_tablespaces.sql) | Creates the tablespaces and sets the user's defaults and quotas | `yves_admin` |
| [`04_archive_log.sql`](database/setup/04_archive_log.sql) | Shows the archive log mode and enables `ARCHIVELOG` (local only) | `SYS AS SYSDBA` |
| [`05_verify.sql`](database/setup/05_verify.sql) | Verifies the setup and saves the output to a text file | `SYS AS SYSDBA` |

### Evidence
| Task | Screenshots |
|---|---|
| PDB created and open | [01](screenshots/01_create_pdb.png) |
| Admin user connected | [02](screenshots/02_admin_connection.png) |
| Tablespaces created | [03a](screenshots/03_tablespaces_1.png), [03b](screenshots/03_tablespaces_2.png) |
| Archive log mode | [04](screenshots/04_archivelog_after.png) |
| Verification queries | [05a](screenshots/05_verify_1.png), [05b](screenshots/05_verify_2.png), [output](screenshots/05_verify_output.txt) |
| EM Express | [Login](screenshots/06_em_login.png), [Home](screenshots/07_em_home.png), [Tablespaces](screenshots/08_em_tablespaces.png) |

## Phase IV – Tables, Data Loading and Validation
In this phase, the logical design from Phase II is built as Oracle tables in the Phase III PDB. The raw dataset is then loaded, cleaned and validated.

### Design
- **ERD:** [`docs/design/erd.png`](docs/design/erd.png) (source: [`erd.drawio`](docs/design/erd.drawio)), in crow's-foot notation. Each relationship is labelled with its delete rule.
- **Data dictionary:** [`docs/design/data_dictionary.md`](docs/design/data_dictionary.md) gives the purpose, normalisation and keys of each table, a reason for every column, the foreign-key decision table and the index and view justifications.
- **Tables:** 11 tables in Third Normal Form (3NF), each with a surrogate primary key (`NUMBER GENERATED BY DEFAULT AS IDENTITY`). Tables are stored in `klarify_data` and indexes in `klarify_idx`.

### Constraints
| Type | Count | Example |
|---|---|---|
| Primary key | 11 | `pk_clips` |
| Foreign key | 16 | `fk_clips_recording_sessions` |
| Unique | 14 | `uq_clips_clip_code` |
| Check and NOT NULL | 81 | `ck_reviews_comment_text` (a rejection needs a comment) |
| Default | 12 | `clips.status` defaults to `PENDING` |

Every constraint is named, and all are `ENABLED` and `VALIDATED`. The foreign keys use three delete rules: 3 `ON DELETE CASCADE`, 4 `ON DELETE SET NULL` and 9 `NO ACTION`.

### Indexes and Views
- **Indexes:** 39 in total, including an index on every foreign key column, two composite indexes and one function-based unique index (`LOWER(email)`). With the composite index `idx_clips_status_session_id`, the rework-queue query changes from a full table scan (cost 11) to an index range scan (cost 5).
- **Views:** `vw_clip_details` (reporting view that joins five tables), `vw_session_progress` (summary view with `GROUP BY`) and `vw_approved_dataset` (protected view, `WITH READ ONLY`, so the verified dataset cannot be changed through it).

### Data Loading
1. **Staging:** an external table reads `tts-dataset.csv` into `stg_tts_raw`, with every column as text so that no row is rejected (3,992 lines).
2. **Cleaning:** 12 steps trim spaces, split the clip code from the text, remove the quotes, convert text to numbers and dates, and check for duplicates. The number of rows changed by each step is recorded in `stg_clean_log`.
3. **Loading:** parent tables are loaded before child tables, giving 20 sessions, 3,992 clips and 3,992 transcripts.

The raw dataset contains no users, corrections or reviews. To test the workflow, generated test data was added: 15 users, 477 transcript versions, 742 reviews and 38 flags. The corrections are real fixes of the real sentences.

### Validation
- Row counts match between staging and the tables (3,992 lines, 3,992 clips, 3,992 transcripts). No row was lost and no text was changed.
- None of the 16 foreign keys has an orphan row.
- All constraints are still `ENABLED` and `VALIDATED` after the load.
- Test queries with joins, `GROUP BY`, subqueries and views return correct results.

### Scripts
All scripts connect as `yves_admin` and are run in this order.

| Folder | Scripts |
|---|---|
| [`database/ddl/`](database/ddl/) | `01_create_tables.sql`, `02_constraints.sql`, `03_indexes.sql`, `04_views.sql` |
| [`database/dml/`](database/dml/) | `05_staging_load.sql`, `06_clean.sql`, `07_load_tables.sql` |
| [`database/tests/`](database/tests/) | `08_constraint_tests.sql`, `09_cascade_tests.sql`, `10_validation.sql` |
| [`queries/`](queries/) | `01_joins.sql`, `02_group_by.sql`, `03_subqueries.sql`, `04_view_queries.sql`, `05_execution_plan.sql` |

`05_staging_load.sql` reads the file from `/opt/oracle/klarify_raw/` inside the database server, so the CSV must be copied there first.

### Evidence
Screenshots are in [`screenshots/phase4/`](screenshots/phase4/).

| Task | Screenshots |
|---|---|
| Tables, constraints, indexes, views | [01](screenshots/phase4/01_create_tables.png), [02](screenshots/phase4/02_constraints.png), [03](screenshots/phase4/03_indexes.png), [04](screenshots/phase4/04_views.png) |
| Staging, cleaning, loading | [05](screenshots/phase4/05_staging_load.png), [06](screenshots/phase4/06_clean.png), [07](screenshots/phase4/07_load_tables.png) |
| Constraint tests | [08a](screenshots/phase4/08_constraint_tests_1.png), [08b](screenshots/phase4/08_constraint_tests_2.png), [08c](screenshots/phase4/08_constraint_tests_3.png), [list](screenshots/phase4/08_constraint_list.png), [status](screenshots/phase4/08_constraint_status.png) |
| Delete rules | [09a](screenshots/phase4/09_cascade_tests_1.png), [09b](screenshots/phase4/09_cascade_tests_2.png) |
| Validation | [10a](screenshots/phase4/10_validation_1.png), [10b](screenshots/phase4/10_validation_2.png), [10c](screenshots/phase4/10_validation_3.png) |
| Test queries | [Joins](screenshots/phase4/q01_joins.png), [GROUP BY](screenshots/phase4/q02_group_by.png), [Subqueries](screenshots/phase4/q03_subqueries.png), [Views a](screenshots/phase4/q04_view_queries_1.png), [Views b](screenshots/phase4/q04_view_queries_2.png) |
| Execution plan | [Before](screenshots/phase4/q05_execution_plan_1.png), [After](screenshots/phase4/q05_execution_plan_2.png) |

## Phase V – PL/SQL Development
In this phase, the business rules of Klarify were written in PL/SQL on the Phase IV tables. The design questions are answered in [`plsql/README.md`](plsql/README.md) before the code.

### Objects
| Type | Objects | Purpose |
|---|---|---|
| Package | `pkg_klarify` | Shared constants and exceptions; `resolve_flag` and `export_approved_dataset`; private helpers `log_action` and `set_clip_status` |
| Functions | `fn_normalize_text`, `fn_approval_count`, `fn_is_valid_status_change`, `fn_current_text` | Clean a correction, count approvals, check a status change, return the current text |
| Procedures | `prc_submit_correction`, `prc_review_version`, `prc_flag_clip`, `prc_assign_pending_clips` | Save a correction, record a review, flag a clip, assign clips in bulk |

The code enforces the main business rules: two approvals are needed (rule 1), a reviewer cannot review their own work (rule 2), and an approved clip cannot be edited (rule 3).

### Key Techniques
- **Parameters:** each procedure uses `IN` and `OUT` parameters; `prc_assign_pending_clips` uses an `IN OUT` batch size.
- **Bulk processing:** an explicit cursor with `BULK COLLECT ... LIMIT` and `FORALL` assigns pending clips in batches.
- **Exceptions:** twelve named exceptions (-20001 to -20012) give clear messages. `NO_DATA_FOUND` and `DUP_VAL_ON_INDEX` are turned into these codes.
- **Transactions:** each procedure sets a `SAVEPOINT` and rolls back to it on error. The caller decides when to `COMMIT`.
- **Code quality:** every variable uses `%TYPE` or `%ROWTYPE`, and values that may change are package constants.

### Analytics
Five window-function queries answer business questions. The results are explained in [`plsql/analytics/README.md`](plsql/analytics/README.md).

| Question | Function | Finding |
|---|---|---|
| Which reviewers do the most work? | `RANK`, `RATIO_TO_REPORT` | Work is shared evenly (about 20% each) |
| How does the approved share grow? | Running `SUM` | 265 clips (6.64%) are approved |
| Which sentences are missing? | `LAG` | 86 missing sentence numbers in 18 sessions |
| Which contributors are most accurate? | `DENSE_RANK`, `NTILE` | Approval rates range from 45.7% to 68.2% |
| How many corrections are made each day? | `LAG` | About 34 corrections per day |

### Testing
Every subprogram has normal, edge-case and invalid tests. Each result is stored in the `test_log` table with the expected result, the actual result and `PASS` or `FAIL`.

- **65 tests** were run, and **all 65 passed**.
- A failed call leaves the data unchanged, which proves the rollback works.
- All objects are `VALID`, and `USER_ERRORS` has no rows.

### Scripts
All scripts connect as `yves_admin` and are run in this order.

| Folder | Scripts |
|---|---|
| [`plsql/packages/`](plsql/packages/), [`plsql/functions/`](plsql/functions/), [`plsql/procedures/`](plsql/procedures/) | `01` to `10`, numbered in compile order |
| [`tests/`](tests/) | `00_test_setup.sql` to `09_compile_check.sql` |
| [`plsql/analytics/`](plsql/analytics/) | `01_reviewer_workload.sql` to `05_daily_corrections.sql` |

### Evidence
Screenshots are in [`screenshots/phase5/`](screenshots/phase5/).

| Task | Screenshots |
|---|---|
| Function tests | [Functions](screenshots/phase5/t01_functions.png) |
| Procedure tests | [Correction](screenshots/phase5/t02_submit_correction.png), [Review](screenshots/phase5/t03_review_version.png), [Flag](screenshots/phase5/t04_flag_clip.png), [Bulk assignment](screenshots/phase5/t05_assign_pending_clips.png) |
| Package tests | [pkg_klarify](screenshots/phase5/t06_pkg_klarify.png) |
| Transactions | [COMMIT, ROLLBACK, SAVEPOINT](screenshots/phase5/t07_transactions.png) |
| Test summary and compilation | [Results](screenshots/phase5/t08_test_results.png), [Compile check](screenshots/phase5/t09_compile_check.png) |
| Analytics | [01](screenshots/phase5/a01_reviewer_workload.png), [02](screenshots/phase5/a02_approval_progress.png), [03](screenshots/phase5/a03_missing_sentences.png), [04](screenshots/phase5/a04_contributor_quality.png), [05](screenshots/phase5/a05_daily_corrections.png) |

## Phase VI – Advanced Programming and Auditing
In this phase, a mandatory rule was added: no INSERT, UPDATE or DELETE on weekdays (Monday to Friday) or on public holidays of the upcoming month. Every attempt, allowed or denied, is recorded in an audit log. The full report, with answers to the eight questions, is [docs/phase6_report.pdf](docs/phase6_report.pdf).

### Objects
| Script | Object | Purpose |
|---|---|---|
| [01](plsql/triggers/01_holidays_audit_tables.sql) | `HOLIDAYS`, `DML_AUDIT_LOG` | Fixed holidays (month and day, valid every year), movable holidays (full date) and the audit log |
| [02](plsql/triggers/02_fn_check_day.sql) | `fn_check_day` | Returns why a date is blocked, or NULL if changes are allowed |
| [03](plsql/triggers/03_pkg_dml_audit.sql) | `pkg_dml_audit` | Applies the rule, writes audit rows and holds the test clock |
| [04](plsql/triggers/04_simple_triggers.sql) | 10 statement triggers | Apply the rule to all tables except `CLIPS` and the log tables |
| [05](plsql/triggers/05_trg_clips_compound.sql) | `trg_clips_compound` | Applies the rule to `CLIPS`, blocks deletes of more than 100 clips, logs one row per statement |
| [06](plsql/triggers/06_prc_search_clips.sql) | `prc_search_clips` | Dynamic search protected by bind variables, `DBMS_ASSERT` and an allow-list |
| [07](plsql/triggers/07_security.sql) | 3 roles, 3 users | Read-only, contributor and reviewer access through views and procedures only |

### Key Points
- **Auditing:** denied attempts are written by an autonomous transaction, so they stay in the log after the change is cancelled.
- **Testing:** a session-level test clock, available only to the owner, simulates weekend and holiday dates.
- **Performance:** a set-based UPDATE of 200 clips needed 15 recursive executions, against 950 for a row-by-row loop, and was about 16 times faster.

### Scripts
Run in this order: `plsql/triggers/01` to `07`, then [`tests/phase6/01`](tests/phase6/) to `06`, the audit queries [`queries/06`](queries/06_audit_log.sql) to [`08`](queries/08_audit_summary.sql), and the trace scripts in [`trace/`](trace/). The TKPROF output is in [`trace/txn_a_row_by_row.txt`](trace/txn_a_row_by_row.txt) and [`trace/txn_b_set_based.txt`](trace/txn_b_set_based.txt).

Since this phase, the Phase V procedures and tests can change data only on weekends that are not holidays. On a weekday, they must be run with a simulated weekend date.

### Evidence
All screenshots are in [`screenshots/phase6/`](screenshots/phase6/) and show the PDB name.

| Test | Screenshot |
|---|---|
| Weekday changes denied | [t01_weekday_denied_2](screenshots/phase6/t01_weekday_denied_2.png) |
| Weekend changes allowed | [t02_weekend_allowed](screenshots/phase6/t02_weekend_allowed.png) |
| Holiday changes denied | [t03_holiday_denied_1](screenshots/phase6/t03_holiday_denied_1.png), [t03_holiday_denied_2](screenshots/phase6/t03_holiday_denied_2.png) |
| Mass delete blocked | [t04_compound_guard](screenshots/phase6/t04_compound_guard.png) |
| Users without privileges blocked | [t05_privileges_1](screenshots/phase6/t05_privileges_1.png) to [t05_privileges_4](screenshots/phase6/t05_privileges_4.png) |
| SQL injection fails | [t06_sql_injection_1](screenshots/phase6/t06_sql_injection_1.png), [t06_sql_injection_2](screenshots/phase6/t06_sql_injection_2.png) |
| Audit log | [q06_audit_log_1](screenshots/phase6/q06_audit_log_1.png), [q06_audit_log_2](screenshots/phase6/q06_audit_log_2.png), [q07_denied_attempts](screenshots/phase6/q07_denied_attempts.png), [q08_audit_summary](screenshots/phase6/q08_audit_summary.png) |
| TKPROF comparison | [tr_a_row_by_row](screenshots/phase6/tr_a_row_by_row.png), [tr_b_set_based](screenshots/phase6/tr_b_set_based.png) |

## Repository Structure
```
docs/research/       Research log
docs/proposal/       Project proposal
docs/presentation/   Presentation slides
docs/business_process/   Phase I diagram and explanation
docs/design/         ERD, ERD source and data dictionary
database/setup/      Phase III PDB setup scripts
database/ddl/        Phase IV tables, constraints, indexes and views
database/dml/        Phase IV staging, cleaning and loading
database/tests/      Phase IV constraint, delete-rule and validation tests
queries/             Phase IV test queries and Phase VI audit queries
screenshots/         Phase III screenshots and query output
screenshots/phase4/  Phase IV screenshots
plsql/               Phase V package, functions, procedures and analytics
tests/               Phase V test scripts and recorded results
screenshots/phase5/  Phase V screenshots
plsql/triggers/      Phase VI holidays, audit log, triggers and security
tests/phase6/        Phase VI test scripts
trace/               Phase VI trace scripts and TKPROF output
screenshots/phase6/  Phase VI screenshots
docs/phase6_report.pdf  Phase VI report
data/raw/            Raw dataset, exactly as downloaded
data/                Dataset card
innovation/          Innovation documentation
```

## Project Phases
| Phase | Focus | Status |
|---|---|---|
| 0 | Research, data source and proposal | Completed |
| I | Business process modeling | Completed |
| II | Data sourcing and normalization | Completed |
| III | Pluggable database creation | Completed |
| IV | Tables and data loading | Completed |
| V | PL/SQL development | Completed |
| VI | Advanced programming and auditing | Completed |
| VII | Documentation, innovation and final presentation | Not started |

## References
mbazaNLP. (2023). *Kinyarwanda TTS dataset* [Data set]. Hugging Face. https://huggingface.co/datasets/mbazaNLP/kinyarwanda-tts-dataset

Mozilla Foundation. (n.d.). *Common Voice*. Retrieved November 13, 2026, from https://commonvoice.mozilla.org/

National Institute of Statistics of Rwanda. (2023). *Fifth Rwanda Population and Housing Census, 2022: Thematic report on education characteristics of the population*. https://statistics.gov.rw/sites/default/files/documents/2025-02/Education.pdf

Novotney, S., & Callison-Burch, C. (2010). Cheap, fast and good enough: Automatic speech recognition with non-expert transcription. In *Proceedings of Human Language Technologies: The 2010 Annual Conference of the North American Chapter of the Association for Computational Linguistics* (pp. 207–215). Association for Computational Linguistics. https://aclanthology.org/N10-1024/

Oracle. (n.d.). *Executing PL/SQL*. In *node-oracledb documentation*. Retrieved November 13, 2026, from https://node-oracledb.readthedocs.io/en/latest/user_guide/plsql_execution.html

Rutunda, S., Kabanda, K., & Stan, A. (2023). *Kinyarwanda TTS: Using a multi-speaker dataset to build a Kinyarwanda TTS model* [Paper presentation]. ICLR 2023 Workshop on AfricaNLP, Kigali, Rwanda. https://openreview.net/forum?id=1gLgrqWnHF

Details of each source are in the [research log](docs/research/research_log.md).
