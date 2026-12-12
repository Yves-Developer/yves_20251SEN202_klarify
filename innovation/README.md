# Innovation: Klarify Web Application

**Type:** User interface (option named in Phase 0)

Klarify Web is a web application connected to the Oracle PDB `FRI_D_20251SEN202_YVES_KLFY_DB`. Contributors listen to Kinyarwanda audio clips and correct the transcripts, reviewers approve or reject the corrections, and administrators resolve flagged clips and monitor the audit log. The application contains no business rules. Every change is made by calling the PL/SQL procedures from Phase V, and the triggers from Phase VI still allow or deny each change.

## What It Does

| Page | User | Function | Database object used |
|---|---|---|---|
| Sign in | All | Choose a Klarify user | `vw_app_users` |
| Correct | Contributor | Play a clip, correct its transcript or flag it | `prc_submit_correction`, `prc_flag_clip`, `prc_assign_pending_clips` |
| Review | Reviewer | Compare the original and corrected text, then approve or reject | `prc_review_version`, `vw_review_queue`, `fn_approval_count` |
| Flags | Admin | Return a flagged clip to the queue or archive it | `pkg_klarify.resolve_flag`, `vw_open_flags` |
| Dashboard | All | Clips per status, corrections per error type, reviewer rank, session progress | `vw_status_summary`, `vw_error_type_summary`, `vw_reviewer_workload` (RANK), `vw_session_progress` |
| Search | All | Search transcripts safely | `prc_search_clips` (Phase VI) |
| Security | Admin | Audit totals, denied attempts per user per day, latest audit rows, bypass test | `vw_audit_recent`, `vw_denied_daily` |

## Tools and Versions

| Tool | Version | Purpose |
|---|---|---|
| Oracle Database | 21c XE (Docker) | Data, PL/SQL and triggers |
| Node.js | 24.21.0 | Runtime |
| Next.js | 16.5.1 | Web framework (App Router, Server Actions) |
| React | 19.3.1 | User interface |
| TypeScript | 5.9.3 | Type checking |
| node-oracledb | 6.10.0 | Oracle driver (thin mode; no Oracle client needed) |
| Tailwind CSS | 4.3.3 | Styling |
| shadcn/ui | 4.24.1 | Interface components |

## Security

1. **Least privilege.** The application connects as `KLARIFY_APP`, created by [`08_app_access.sql`](../plsql/triggers/08_app_access.sql). This account has `SELECT` on 14 views and `EXECUTE` on the procedures and the package only. It has no `INSERT`, `UPDATE` or `DELETE` privilege on any table, so a direct `UPDATE` fails with ORA-00942.
2. **Rules stay in PL/SQL.** Roles, clip statuses, self-review and the two-approval rule are checked by the procedures. The weekday and holiday rule is checked by the Phase VI triggers. On a weekday, a correction made in the application is denied with ORA-20101.
3. **Auditing.** The application stores the signed-in user in `CLIENT_IDENTIFIER`. Each row in `DML_AUDIT_LOG` therefore records both the database user (`KLARIFY_APP`) and the application user (for example `contrib01`).
4. **SQL injection.** All queries use bind variables. The search page calls `prc_search_clips`, which binds the search text and checks the sort column with `DBMS_ASSERT` and a whitelist.
5. **No secrets in the repository.** The password is kept in `.env.local`, which git ignores. Only `.env.example` with placeholders is committed. The `KLARIFY_APP` password is typed when script 08 runs and is never stored in a file.
6. **Audio files.** The audio route accepts only file names in the dataset format (`TTS <session>_<sentence>.wav`), so no other file can be read.

**Demo date.** Changes are allowed only on weekends. To show an allowed change during a weekday presentation, the owner can set a demo date. Only `YVES_ADMIN` can call this procedure, every change of the date is written to the audit log, and the application shows a banner while a demo date is active.

```sql
EXEC pkg_dml_audit.set_demo_date(DATE '2026-12-12')
EXEC pkg_dml_audit.clear_demo_date
```

## How to Connect and Run

**Requirements:** Node.js 20 or later, the Klarify PDB running in Docker (host port 1522), and the audio files of the dataset.

1. Run the database scripts up to Phase VI inside the container, as described in [How to Run](../README.md#how-to-run). Then, in the same SQL\*Plus session, create the application account (SQL\*Plus asks for its password):
   ```sql
   @plsql/triggers/08_app_access.sql
   ```
2. Create the environment file and fill in your own values:
   ```bash
   cd innovation/klarify-web
   cp .env.example .env.local
   ```
   | Variable | Value |
   |---|---|
   | `ORACLE_USER` | `klarify_app` |
   | `ORACLE_PASSWORD` | `<your_password>` |
   | `ORACLE_CONNECT_STRING` | `localhost:1522/fri_d_20251sen202_yves_klfy_db` |
   | `ORACLE_SCHEMA` | `YVES_ADMIN` |
   | `AUDIO_DIR` | Folder that holds the dataset WAV files |
3. Install, build and start the application:
   ```bash
   npm install
   npm run build
   npm start
   ```
4. Open http://localhost:3000. The footer of every page shows the PDB name and the database user.

Production mode (`npm run build` and `npm start`) is recommended. Development mode (`npm run dev`) compiles each page on its first visit and is slow on a computer with 8 GB of memory.

## Source Files

| Path | Content |
|---|---|
| `klarify-web/lib/db.ts` | Connection pool, `CLIENT_IDENTIFIER`, commit and rollback |
| `klarify-web/lib/session.ts` | Signed-in user, checked against `vw_app_users` |
| `klarify-web/lib/diff.ts` | Word-level difference between two transcripts |
| `klarify-web/app/actions.ts` | Server Actions that call the PL/SQL procedures |
| `klarify-web/app/api/audio/[name]/route.ts` | Serves one audio file |
| `klarify-web/app/*/page.tsx` | One file per page |

## Screenshots

| | |
|---|---|
| ![Sign in](screenshots/01_sign_in.png) Sign in, with the PDB name in the footer | ![Correction](screenshots/02_correct_submitted.png) Correction allowed on a Saturday |
| ![Review](screenshots/03_review_diff.png) Review with highlighted changes | ![Weekday denied](screenshots/04_weekday_denied.png) Correction denied on a weekday (ORA-20101) |
| ![Security](screenshots/05_security.png) Direct UPDATE refused (ORA-00942) | ![Audit rows](screenshots/05b_audit_rows.png) Denied attempt logged with `KLARIFY_APP` and `contrib01` |
| ![Flags](screenshots/06_flags.png) Open flags | ![Dashboard](screenshots/07_dashboard.png) Dashboard |
| ![Dashboard tables](screenshots/07b_dashboard_tables.png) Reviewer rank and session progress | ![Search injection](screenshots/08_search_injection.png) Injection in the search text finds nothing |
| ![Sort injection](screenshots/09_sort_injection.png) Injection in the sort column (ORA-20103) | |

## Limitations

The sign-in is a demonstration: users choose their name without a password, because the `USERS` table has no credentials. This does not weaken the rules, because the procedures check each user's role and status again. A real deployment would add password or single sign-on authentication.
