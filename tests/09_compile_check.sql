/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 09_compile_check.sql - proof that every PL/SQL object compiled
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Every procedure, function and package must be VALID
COLUMN object_name FORMAT A28
COLUMN object_type FORMAT A14
SELECT object_name, object_type, status,
       TO_CHAR(last_ddl_time, 'YYYY-MM-DD HH24:MI') AS compiled_at
FROM   user_objects
WHERE  object_type IN ('PACKAGE', 'PACKAGE BODY', 'PROCEDURE', 'FUNCTION')
ORDER  BY object_type, object_name;

-- Compilation errors (expect no rows)
COLUMN name FORMAT A28
COLUMN text FORMAT A80
SELECT name, type, line, position, text
FROM   user_errors;

SELECT COUNT(*) AS invalid_objects
FROM   user_objects
WHERE  status = 'INVALID';

SHOW CON_NAME
SHOW USER
