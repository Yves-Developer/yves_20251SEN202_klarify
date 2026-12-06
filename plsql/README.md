# Phase V – PL/SQL Development

**Name:** MUGISHA Yves · **Student ID:** 20251SEN202 · **Group:** Friday Group D · **Project:** Klarify

This phase adds the business logic of Klarify to the tables built in Phase IV. The logic follows the review workflow from Phase I: a contributor corrects a transcript, two reviewers approve it, and approved clips form the verified dataset. Problem clips are flagged and resolved by an admin.

## Objects

| # | Object | Type | Purpose |
|---|---|---|---|
| 01 | `pkg_klarify` (spec) | Package | Shared constants, named exceptions and the public flag and export procedures |
| 02 | `fn_normalize_text` | Function (calculation) | Cleans a corrected text: single spaces, capital first letter, full stop at the end |
| 03 | `fn_approval_count` | Function (calculation) | Counts the distinct reviewers who approved a version |
| 04 | `fn_is_valid_status_change` | Function (validation) | Checks whether a clip may move from one status to another |
| 05 | `fn_current_text` | Function (lookup) | Returns the latest text of a clip, or its original text if it has no version |
| 06 | `pkg_klarify` (body) | Package | `resolve_flag`, `export_approved_dataset` and the private helpers `log_action` and `set_clip_status` |
| 07 | `prc_submit_correction` | Procedure | Saves a new transcript version and sends the clip to review |
| 08 | `prc_review_version` | Procedure | Records a review decision and approves the clip after two approvals |
| 09 | `prc_flag_clip` | Procedure | Reports a problem with a clip and puts it on hold |
| 10 | `prc_assign_pending_clips` | Procedure | Assigns a batch of pending clips to a contributor (bulk processing) |

The scripts are numbered in the order they must be run. The package spec comes first because the functions and procedures use its constants and exceptions. The body comes after the functions because it calls `fn_is_valid_status_change`.

### Clip workflow

| From | Allowed next status |
|---|---|
| `PENDING` | `IN_REVIEW` (correction), `FLAGGED` |
| `IN_REVIEW` | `APPROVED`, `NEEDS_REWORK`, `IN_REVIEW` (new correction), `FLAGGED` |
| `NEEDS_REWORK` | `IN_REVIEW`, `FLAGGED` |
| `FLAGGED` | `PENDING` (flag returned), `ARCHIVED` (flag archived) |
| `APPROVED`, `ARCHIVED` | None (final) |

## Design Questions

### 1. Which tasks change data, and which parameters does each task need?

| Task | Procedure | IN | OUT | IN OUT |
|---|---|---|---|---|
| Correct a transcript | `prc_submit_correction` | clip, editor, new text, error type code | new version number | – |
| Review a version | `prc_review_version` | version, reviewer, decision, comment | new clip status | – |
| Flag a clip | `prc_flag_clip` | clip, user, error type code, reason | new flag id | – |
| Assign work | `prc_assign_pending_clips` | contributor | – | batch size: the requested number goes in, the number actually assigned comes out |
| Resolve a flag | `pkg_klarify.resolve_flag` | flag, admin, resolution | new clip status | – |
| Export the dataset | `pkg_klarify.export_approved_dataset` | maximum rows | rows exported | – |

The OUT parameters return what the caller needs next, such as the version number to show the user. The batch size is IN OUT because fewer clips than requested may be pending.

### 2. What must the system calculate, validate or look up, and where is each function called?

| Function | Kind | Called from |
|---|---|---|
| `fn_normalize_text` | Calculation | `prc_submit_correction`, before the text is saved |
| `fn_approval_count` | Calculation | `prc_review_version`, to decide if a clip is approved; reports |
| `fn_is_valid_status_change` | Validation | Every procedure that changes `clips.status` |
| `fn_current_text` | Lookup | `prc_submit_correction` (to detect an unchanged text), reports and SQL queries |

### 3. Which subprograms belong together, and which stay hidden?

Flag handling and dataset export are admin tasks that share the same status and audit logic, so they are grouped in `pkg_klarify`. The package spec also holds the constants and exceptions that all objects share. Two helpers are **private** (declared only in the body):

- `log_action` writes to `AUDIT_LOG`. It is hidden so that no user can write false audit rows.
- `set_clip_status` changes a clip's status only after `fn_is_valid_status_change` allows it. It is hidden so that statuses cannot be changed without this check.

The correction, review, flag and assignment procedures are standalone because contributors and reviewers call them directly, and each one is a separate permission.

### 4. Which process handles many rows, and when is bulk processing faster?

Assigning work: a contributor may receive 50 or more of the 3,542 pending clips at once. `prc_assign_pending_clips` reads them with an explicit cursor and `BULK COLLECT ... LIMIT`, then updates them with one `FORALL` statement per batch. This needs one switch between PL/SQL and SQL per batch instead of one per row, which is much faster when the batch is large. For a single row, a normal `UPDATE` is simpler and just as fast.

### 5. Which business questions need ranking, row comparison or a running total?

| Analysis | Question | Window function |
|---|---|---|
| 01 | Which reviewers do the most work, and how often do they reject? | `RANK`, `RATIO_TO_REPORT` |
| 02 | How does the share of approved clips grow across the sessions? | Running `SUM` |
| 03 | Which sentence numbers are missing in each session? | `LAG` |
| 04 | Which contributors have the highest approval rate? | `DENSE_RANK`, `NTILE` |
| 05 | How many corrections are made each day, compared with the day before? | `LAG` |

### 6. What can go wrong, and what does the user see?

Each error has its own code and a message that names the problem and the value involved.

| Code | Exception | When it is raised | Example message |
|---|---|---|---|
| -20001 | `e_self_review` | A reviewer reviews their own version | Reviewer 5 cannot review a version they edited |
| -20002 | `e_clip_locked` | Edit of an approved or archived clip | Clip TTS_1_21 is APPROVED and cannot be edited |
| -20003 | `e_invalid_status` | A status change the workflow does not allow | Clip TTS_1_8 cannot move from FLAGGED to IN_REVIEW |
| -20004 | `e_inactive_user` | The user account is not active | User 12 is not active |
| -20005 | `e_wrong_role` | The user has the wrong role for the task | Only REVIEWER users can review |
| -20006 | `e_unknown_error_type` | The error type code does not exist | Unknown error type: TYPO |
| -20007 | `e_not_latest_version` | Review of an old version | Version 3 is not the latest version |
| -20008 | `e_flag_not_open` | Resolution of a closed flag | Flag 4 is already resolved |
| -20009 | `e_invalid_input` | Empty text, bad decision, missing comment, bad batch size | A rejection needs a comment |
| -20010 | `e_no_change` | The correction equals the current text | The correction does not change the text |
| -20011 | `e_already_reviewed` | Second review by the same reviewer | Reviewer 4 has already reviewed version 9 |
| -20012 | `e_not_found` | A clip, user, version or flag id does not exist | Clip 99999 does not exist |

Predefined exceptions are caught and turned into these codes: `NO_DATA_FOUND` becomes -20012 or -20006, and `DUP_VAL_ON_INDEX` becomes -20011. Any other error is passed on unchanged after the rollback, so that it is never hidden.

### 7. Which operations must succeed or fail as one unit?

- **A correction:** the new version and the clip status change.
- **A review:** the review row and the clip status change.
- **A flag:** the flag row and the clip status change.
- **A flag resolution:** the flag update and the clip status change.

Each procedure sets a `SAVEPOINT` at the start. If any step fails, it rolls back to that savepoint and raises the error, so the unit is undone and earlier work by the caller is kept.

## Implementation Questions

### 1. Which business problem does each subprogram solve, and why in the database?

Each subprogram enforces a rule from Phase II: two approvals (`prc_review_version`), no self-review (`prc_review_version`), no edits to approved clips (`prc_submit_correction`) and a valid workflow (`fn_is_valid_status_change`). In the database, these rules apply to every client: a web app, a script or SQL Developer. If they lived only in the application, a user could break them by writing to the tables directly.

### 2. How does the code survive a change in column type or size?

Every parameter and variable that holds column data is declared with `%TYPE` or `%ROWTYPE`, for example `p_clip_id IN clips.clip_id%TYPE`. If `clips.status` grows from `VARCHAR2(15)` to `VARCHAR2(20)`, the code compiles again with the new size and needs no edits.

### 3. Which values may change, and how are they kept out of the code?

The number of approvals needed (2), the status names, the roles and the default batch size (50) are constants in the `pkg_klarify` spec, such as `c_approvals_needed`. If the rule changes to three approvals, only one line changes. Error type codes are looked up in `ERROR_TYPES` by code, never by id.

### 4. Which Oracle errors can each subprogram raise, and how are they explained?

All subprograms can meet `NO_DATA_FOUND` (an id does not exist). `prc_review_version` can meet `DUP_VAL_ON_INDEX` (`uq_reviews_reviewer_id`). Each handler catches these and raises the matching code from the table above with a clear message. The business-rule errors -20001 to -20011 are raised by the code before Oracle would reject the row.

### 5. Where should each COMMIT happen?

In the calling program, not inside the procedures. A caller often needs several calls to succeed together, for example a flag and its resolution in one admin session. A COMMIT inside a procedure would end the caller's transaction too early. The procedures use `SAVEPOINT` and `ROLLBACK TO SAVEPOINT` to undo only their own work. The one exception is `log_action`: it is an autonomous transaction, so a denied action stays in the audit log even when the main work is rolled back.

### 6. What does each window-function result tell the business?

Each script in `plsql/analytics/` states its question, and the results are explained in [`analytics/README.md`](analytics/README.md). For example, the reviewer ranking shows whether the work is shared evenly, and an admin can use it to assign more versions to reviewers with a light load.

### 7. How is it proven that every object compiled?

Each script ends with `SHOW ERRORS`. The test script `tests/09_compile_check.sql` lists every procedure, function and package from `USER_OBJECTS` with its status (`VALID`), and shows that `USER_ERRORS` has no rows.

### 8. Which naming convention is used, and why does it matter?

| Item | Prefix | Example |
|---|---|---|
| Procedure | `prc_` | `prc_review_version` |
| Function | `fn_` | `fn_approval_count` |
| Package | `pkg_` | `pkg_klarify` |
| Cursor | `cur_` | `cur_pending_clips` |
| Exception | `e_` | `e_self_review` |
| Parameter | `p_` | `p_clip_id` |
| Variable | `v_` | `v_status` |
| Constant | `c_` | `c_approvals_needed` |
| Collection type | `t_` | `t_clip_ids` |

A convention shows the kind of each name at a glance. It also prevents a common PL/SQL bug: a variable with the same name as a column (`WHERE clip_id = clip_id`) is always true. The `p_` and `v_` prefixes make this impossible.

## Testing

The test scripts are in [`tests/`](../tests/). Every result is written to the `test_log` table with its expected and actual result and `PASS` or `FAIL`, so a reader can compare them in one query. Each subprogram has normal, edge-case and invalid tests. Every test script ends with `ROLLBACK`, so the Phase IV data is not changed. Two exceptions are on purpose: the COMMIT test (T07-04) removes its own committed change, and the denied actions written by `log_action` stay in `AUDIT_LOG`, which test K06-05 proves.
