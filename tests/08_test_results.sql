/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 08_test_results.sql - summary of all recorded test results
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Tests per object and type
COLUMN object_name FORMAT A28
SELECT object_name,
       SUM(CASE WHEN test_type = 'NORMAL'  THEN 1 ELSE 0 END) AS normal,
       SUM(CASE WHEN test_type = 'EDGE'    THEN 1 ELSE 0 END) AS edge,
       SUM(CASE WHEN test_type = 'INVALID' THEN 1 ELSE 0 END) AS invalid,
       SUM(CASE WHEN result = 'PASS' THEN 1 ELSE 0 END)       AS passed,
       SUM(CASE WHEN result = 'FAIL' THEN 1 ELSE 0 END)       AS failed
FROM   test_log
GROUP  BY object_name
ORDER  BY MIN(test_id);

-- Overall result
SELECT COUNT(*) AS total_tests,
       SUM(CASE WHEN result = 'PASS' THEN 1 ELSE 0 END) AS passed,
       SUM(CASE WHEN result = 'FAIL' THEN 1 ELSE 0 END) AS failed
FROM   test_log;

-- Failed tests (expect none)
COLUMN test_id  FORMAT A7
COLUMN expected FORMAT A30
COLUMN actual   FORMAT A80
SELECT test_id, expected, SUBSTR(actual, 1, 80) AS actual
FROM   test_log
WHERE  result = 'FAIL';

SHOW CON_NAME
