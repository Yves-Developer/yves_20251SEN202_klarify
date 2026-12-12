/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 05_test_privileges.sql - users without privileges are blocked
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Test data, read as the owner
COLUMN contrib_id NEW_VALUE contrib_id
COLUMN clip_id    NEW_VALUE clip_id
SET VERIFY OFF
SELECT user_id AS contrib_id FROM users WHERE username = 'contrib01';
SELECT MIN(clip_id) AS clip_id FROM clips WHERE status = 'PENDING';

-- Audit rows written from here on
COLUMN start_id NEW_VALUE start_id NOPRINT
SELECT NVL(MAX(audit_id), 0) AS start_id FROM dml_audit_log;
SET VERIFY OFF

-- ===== 1. Reader: may read the verified dataset only =====
CONNECT yves_reader/&&lab_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW USER
SELECT COUNT(*) AS approved_clips FROM yves_admin.vw_approved_dataset;

-- No privilege on the table (expect ORA-00942)
INSERT INTO yves_admin.clips (session_id, sentence_no, clip_code, file_name)
VALUES (1, 999, 'TTS_1_999', 'TTS 1_999.wav');

-- SELECT only on the view (expect ORA-01031)
UPDATE yves_admin.vw_approved_dataset SET file_name = 'x.wav';

-- No EXECUTE on the procedure (expect PLS-00201)
VARIABLE v_flag NUMBER
EXEC yves_admin.prc_flag_clip(&clip_id, &contrib_id, 'NOISE', 'Noise', :v_flag)

-- ===== 2. Contributor: works only through procedures =====
CONNECT yves_contrib/&&lab_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW USER

-- Direct change of a table (expect ORA-00942)
UPDATE yves_admin.clips SET status = 'APPROVED' WHERE clip_id = &clip_id;

-- The test clock is not granted (expect PLS-00201)
EXEC yves_admin.pkg_dml_audit.set_test_date(DATE '2026-12-12')

-- The granted procedure runs, but the weekday rule still applies (expect ORA-20101 on a weekday)
VARIABLE v_version NUMBER
EXEC yves_admin.prc_submit_correction(&clip_id, &contrib_id, 'Igisubizo gishya', NULL, :v_version)

-- ===== 3. The audit log records the real user =====
CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
COLUMN db_user    FORMAT A13
COLUMN table_name FORMAT A19
COLUMN operation  FORMAT A6
COLUMN result     FORMAT A7
COLUMN rows_n     FORMAT 9999
COLUMN action_at  FORMAT A19
COLUMN message    FORMAT A95 WORD_WRAPPED
SELECT db_user, TO_CHAR(action_time, 'YYYY-MM-DD HH24:MI:SS') AS action_at,
       table_name, operation, result, rows_affected AS rows_n, message
FROM   dml_audit_log
WHERE  audit_id > &start_id
ORDER  BY audit_id;

SHOW CON_NAME
SHOW USER
