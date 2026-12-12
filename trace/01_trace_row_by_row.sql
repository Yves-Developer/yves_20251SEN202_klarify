/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 01_trace_row_by_row.sql - SQL Trace of transaction A (row by row)
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Simulated Saturday, so the change is allowed; everything is rolled back at the end
EXEC pkg_dml_audit.set_test_date(DATE '2026-12-12')
ALTER SESSION SET tracefile_identifier = 'klarify_txn_a';
ALTER SESSION SET timed_statistics = TRUE;
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE)

-- Transaction A: assign 200 pending clips one row at a time (200 UPDATE statements)
DECLARE
  v_contrib users.user_id%TYPE;
BEGIN
  SELECT user_id INTO v_contrib FROM users WHERE username = 'contrib01';
  FOR r IN (SELECT clip_id FROM clips
            WHERE  status = 'PENDING' AND assigned_to IS NULL
            ORDER  BY clip_id FETCH FIRST 200 ROWS ONLY) LOOP
    UPDATE clips SET assigned_to = v_contrib WHERE clip_id = r.clip_id;
  END LOOP;
END;
/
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
