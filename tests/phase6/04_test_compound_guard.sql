/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 04_test_compound_guard.sql - compound trigger blocks mass deletes
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Simulated Saturday, so only the compound trigger's own rule can block the delete
EXEC pkg_dml_audit.set_test_date(DATE '2026-12-12')

SELECT COUNT(*) AS clips_before FROM clips;

-- Audit rows written from here on
COLUMN start_id NEW_VALUE start_id NOPRINT
SELECT NVL(MAX(audit_id), 0) AS start_id FROM dml_audit_log;
SET VERIFY OFF

-- 150 pending clips without flags in one statement: more than the limit of 100
DELETE FROM clips
WHERE  clip_id IN (SELECT clip_id FROM clips c
                   WHERE  c.status = 'PENDING'
                   AND    NOT EXISTS (SELECT 1 FROM flags f WHERE f.clip_id = c.clip_id)
                   FETCH FIRST 150 ROWS ONLY);

SELECT COUNT(*) AS clips_after FROM clips;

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

ROLLBACK;
EXEC pkg_dml_audit.clear_test_date

SHOW CON_NAME
SHOW USER
