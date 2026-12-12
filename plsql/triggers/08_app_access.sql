/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 08_app_access.sql - views and database account for the web application (Phase VII)
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- ===== Views read by the web application =====

-- Users who can sign in to the app (no e-mail addresses)
CREATE OR REPLACE VIEW vw_app_users AS
SELECT user_id, username, full_name, role, is_active
FROM   users;

CREATE OR REPLACE VIEW vw_app_error_types AS
SELECT code, name
FROM   error_types;

-- Latest version of every clip waiting for review
CREATE OR REPLACE VIEW vw_review_queue AS
SELECT v.version_id,
       c.clip_id,
       c.clip_code,
       c.file_name,
       t.original_text,
       v.corrected_text,
       v.version_no,
       v.edited_by                     AS editor_id,
       u.username                      AS editor,
       e.code                          AS error_code,
       fn_approval_count(v.version_id) AS approvals,
       v.created_at
FROM   clips c
JOIN   transcripts t          ON t.clip_id       = c.clip_id
JOIN   transcript_versions v  ON v.transcript_id = t.transcript_id
JOIN   users u                ON u.user_id       = v.edited_by
LEFT JOIN error_types e       ON e.error_type_id = v.error_type_id
WHERE  c.status = 'IN_REVIEW'
AND    v.version_no = (SELECT MAX(v2.version_no) FROM transcript_versions v2
                       WHERE  v2.transcript_id = t.transcript_id);

-- Reviews already given, so a reviewer does not see the same version twice
CREATE OR REPLACE VIEW vw_review_history AS
SELECT r.version_id, r.reviewer_id, u.username AS reviewer,
       r.decision, r.comment_text, r.reviewed_at
FROM   reviews r
JOIN   users u ON u.user_id = r.reviewer_id;

CREATE OR REPLACE VIEW vw_open_flags AS
SELECT f.flag_id, c.clip_code, c.file_name, u.username AS flagged_by,
       e.code AS error_code, f.reason, f.created_at
FROM   flags f
JOIN   clips c        ON c.clip_id       = f.clip_id
JOIN   users u        ON u.user_id       = f.flagged_by
JOIN   error_types e  ON e.error_type_id = f.error_type_id
WHERE  f.status = 'OPEN';

-- Dashboard: clips per status
CREATE OR REPLACE VIEW vw_status_summary AS
SELECT status, COUNT(*) AS clips
FROM   clips
GROUP  BY status;

-- Dashboard: how often each error type is corrected, rejected or flagged
CREATE OR REPLACE VIEW vw_error_type_summary AS
SELECT e.code, e.name,
       (SELECT COUNT(*) FROM transcript_versions v WHERE v.error_type_id = e.error_type_id) AS corrections,
       (SELECT COUNT(*) FROM reviews r             WHERE r.error_type_id = e.error_type_id) AS rejections,
       (SELECT COUNT(*) FROM flags f               WHERE f.error_type_id = e.error_type_id) AS flags
FROM   error_types e;

-- Dashboard: work per reviewer
CREATE OR REPLACE VIEW vw_reviewer_workload AS
SELECT u.username,
       COUNT(*)                                              AS reviews,
       SUM(CASE WHEN r.decision = 'APPROVED' THEN 1 ELSE 0 END) AS approved,
       SUM(CASE WHEN r.decision = 'REJECTED' THEN 1 ELSE 0 END) AS rejected,
       RANK() OVER (ORDER BY COUNT(*) DESC)                  AS workload_rank
FROM   reviews r
JOIN   users u ON u.user_id = r.reviewer_id
GROUP  BY u.username;

-- Security monitoring: latest audit rows and denied attempts per user per day
CREATE OR REPLACE VIEW vw_audit_recent AS
SELECT audit_id, action_time, db_user, app_user, check_date,
       table_name, operation, result, rows_affected, message
FROM   dml_audit_log;

CREATE OR REPLACE VIEW vw_denied_daily AS
SELECT TRUNC(action_time)              AS action_day,
       NVL(app_user, db_user)          AS who,
       COUNT(*)                        AS denied
FROM   dml_audit_log
WHERE  result = 'DENIED'
GROUP  BY TRUNC(action_time), NVL(app_user, db_user);

-- The app shows a banner while the owner has set a demo date
CREATE OR REPLACE VIEW vw_demo_clock AS
SELECT demo_date, set_at
FROM   demo_clock;

-- ===== Role and account for the application =====
-- The app gets no table privileges: it reads views and calls procedures,
-- so it cannot bypass the business rules or the weekday/holiday triggers.
BEGIN
  FOR u IN (SELECT username FROM all_users WHERE username = 'KLARIFY_APP') LOOP
    EXECUTE IMMEDIATE 'DROP USER ' || u.username || ' CASCADE';
  END LOOP;
  FOR r IN (SELECT role FROM dba_roles WHERE role = 'KLARIFY_APP_ROLE') LOOP
    EXECUTE IMMEDIATE 'DROP ROLE ' || r.role;
  END LOOP;
END;
/

CREATE ROLE klarify_app_role;

GRANT SELECT ON vw_app_users          TO klarify_app_role;
GRANT SELECT ON vw_app_error_types    TO klarify_app_role;
GRANT SELECT ON vw_clip_details       TO klarify_app_role;
GRANT SELECT ON vw_session_progress   TO klarify_app_role;
GRANT SELECT ON vw_approved_dataset   TO klarify_app_role;
GRANT SELECT ON vw_review_queue       TO klarify_app_role;
GRANT SELECT ON vw_review_history     TO klarify_app_role;
GRANT SELECT ON vw_open_flags         TO klarify_app_role;
GRANT SELECT ON vw_status_summary     TO klarify_app_role;
GRANT SELECT ON vw_error_type_summary TO klarify_app_role;
GRANT SELECT ON vw_reviewer_workload  TO klarify_app_role;
GRANT SELECT ON vw_audit_recent       TO klarify_app_role;
GRANT SELECT ON vw_denied_daily       TO klarify_app_role;
GRANT SELECT ON vw_demo_clock         TO klarify_app_role;

GRANT EXECUTE ON prc_submit_correction    TO klarify_app_role;
GRANT EXECUTE ON prc_review_version       TO klarify_app_role;
GRANT EXECUTE ON prc_flag_clip            TO klarify_app_role;
GRANT EXECUTE ON prc_assign_pending_clips TO klarify_app_role;
GRANT EXECUTE ON prc_search_clips         TO klarify_app_role;
GRANT EXECUTE ON pkg_klarify              TO klarify_app_role;

-- The password is typed when the script runs; it is never stored in the repository
ACCEPT app_password CHAR PROMPT 'Password for KLARIFY_APP: ' HIDE
SET ECHO OFF
SET VERIFY OFF
CREATE USER klarify_app IDENTIFIED BY "&app_password"
  DEFAULT TABLESPACE klarify_data
  TEMPORARY TABLESPACE klarify_temp
  QUOTA 0 ON klarify_data;
SET VERIFY ON
SET ECHO ON
UNDEFINE app_password

GRANT CREATE SESSION, klarify_app_role TO klarify_app;

-- Confirm: only SELECT on views and EXECUTE on procedures
COLUMN privilege  FORMAT A10
COLUMN table_name FORMAT A26
SELECT privilege, table_name
FROM   user_tab_privs_made
WHERE  grantee = 'KLARIFY_APP_ROLE'
ORDER  BY privilege, table_name;

SHOW CON_NAME
SHOW USER
