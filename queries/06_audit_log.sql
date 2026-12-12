/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 06_audit_log.sql - every attempt, allowed or denied
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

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
ORDER  BY audit_id;

SHOW CON_NAME
SHOW USER
