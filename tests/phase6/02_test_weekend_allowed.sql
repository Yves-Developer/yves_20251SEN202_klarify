/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 02_test_weekend_allowed.sql - changes on a weekend are allowed
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Simulated date: Saturday 12 December 2026 (only the schema owner can set it)
EXEC pkg_dml_audit.set_test_date(TO_DATE('2026-12-12 10:00', 'YYYY-MM-DD HH24:MI'))

COLUMN check_date FORMAT A30
COLUMN rule       FORMAT A20
SELECT TO_CHAR(pkg_dml_audit.get_check_date, 'fmDay DD-Mon-YYYY fmHH24:MI') AS check_date,
       NVL(fn_check_day(pkg_dml_audit.get_check_date), 'allowed') AS rule
FROM   dual;

-- Audit rows written from here on
COLUMN start_id NEW_VALUE start_id NOPRINT
SELECT NVL(MAX(audit_id), 0) AS start_id FROM dml_audit_log;
SET VERIFY OFF

-- INSERT, UPDATE and DELETE of a test row: all allowed and committed (net result: no change)
INSERT INTO error_types (code, name) VALUES ('TEST', 'Test type');
COMMIT;
UPDATE error_types SET name = 'Test type (renamed)' WHERE code = 'TEST';
COMMIT;
DELETE FROM error_types WHERE code = 'TEST';
COMMIT;

-- Compound trigger: one statement on 96 clips gives one audit row with the totals
UPDATE clips SET status = status WHERE session_id = (SELECT session_id FROM recording_sessions WHERE session_no = 1);
COMMIT;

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

EXEC pkg_dml_audit.clear_test_date

SHOW CON_NAME
SHOW USER
