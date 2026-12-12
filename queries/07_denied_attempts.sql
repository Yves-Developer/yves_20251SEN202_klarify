/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 07_denied_attempts.sql - denied attempts with their reason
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
COLUMN check_day FORMAT A16
SELECT db_user, TO_CHAR(action_time, 'YYYY-MM-DD HH24:MI:SS') AS action_at,
       TO_CHAR(check_date, 'DY DD-MON-YYYY') AS check_day, table_name, operation, message
FROM   dml_audit_log
WHERE  result = 'DENIED'
ORDER  BY audit_id;

SHOW CON_NAME
SHOW USER
