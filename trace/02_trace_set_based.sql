/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 02_trace_set_based.sql - SQL Trace of transaction B (one statement)
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Simulated Saturday, so the change is allowed; everything is rolled back at the end
EXEC pkg_dml_audit.set_test_date(DATE '2026-12-12')
ALTER SESSION SET tracefile_identifier = 'klarify_txn_b';
ALTER SESSION SET timed_statistics = TRUE;
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE)

-- Transaction B: assign the same 200 clips with one set-based UPDATE statement
UPDATE clips
SET    assigned_to = (SELECT user_id FROM users WHERE username = 'contrib01')
WHERE  clip_id IN (SELECT clip_id FROM clips
                   WHERE  status = 'PENDING' AND assigned_to IS NULL
                   ORDER  BY clip_id FETCH FIRST 200 ROWS ONLY);
SELECT COUNT(*) AS assigned_in_transaction FROM clips
WHERE  assigned_to = (SELECT user_id FROM users WHERE username = 'contrib01');

EXEC DBMS_SESSION.SESSION_TRACE_DISABLE
ROLLBACK;
EXEC pkg_dml_audit.clear_test_date

-- Trace file to format with TKPROF
COLUMN value FORMAT A90
SELECT value FROM v$diag_info WHERE name = 'Default Trace File';

SHOW CON_NAME
SHOW USER
