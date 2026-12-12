/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 01_test_weekday_denied.sql - INSERT, UPDATE and DELETE on a weekday are denied
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Run on a real weekday: no simulated date is used
EXEC pkg_dml_audit.clear_test_date

COLUMN kigali_now FORMAT A26
COLUMN rule       FORMAT A40
SELECT TO_CHAR(pkg_dml_audit.get_check_date, 'fmDay DD-Mon-YYYY fmHH24:MI') AS kigali_now,
       NVL(fn_check_day(pkg_dml_audit.get_check_date), 'allowed') AS rule
FROM   dual;

-- Audit rows written from here on
COLUMN start_id NEW_VALUE start_id NOPRINT
SELECT NVL(MAX(audit_id), 0) AS start_id FROM dml_audit_log;
SET VERIFY OFF

-- 1. INSERT (simple trigger on ERROR_TYPES)
INSERT INTO error_types (code, name) VALUES ('TEST', 'Test type');

-- 2. UPDATE (compound trigger on CLIPS)
UPDATE clips SET status = 'IN_REVIEW' WHERE clip_id = 2;

-- 3. DELETE (simple trigger on FLAGS)
DELETE FROM flags WHERE flag_id = 1;

-- Every denied attempt is in the audit log, even though each change was cancelled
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
