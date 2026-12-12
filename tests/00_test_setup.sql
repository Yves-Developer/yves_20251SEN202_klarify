/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 00_test_setup.sql - test log table and test helpers (test objects only)
*/

SET ECHO OFF
SET FEEDBACK OFF
SET SERVEROUTPUT ON
SET LINESIZE 220
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

SET ECHO ON

BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE test_log PURGE';
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE != -942 THEN RAISE; END IF;   -- -942: table does not exist yet
END;
/

-- One row per test: expected and actual result side by side
CREATE TABLE test_log (
  test_id     VARCHAR2(10)   CONSTRAINT pk_test_log PRIMARY KEY,
  object_name VARCHAR2(40)   CONSTRAINT nn_test_log_object_name NOT NULL,
  test_type   VARCHAR2(7)    CONSTRAINT ck_test_log_test_type CHECK (test_type IN ('NORMAL', 'EDGE', 'INVALID')),
  description VARCHAR2(100),
  expected    VARCHAR2(200),
  actual      VARCHAR2(400),
  result      VARCHAR2(4)    CONSTRAINT ck_test_log_result CHECK (result IN ('PASS', 'FAIL')),
  run_at      TIMESTAMP      DEFAULT SYSTIMESTAMP
) TABLESPACE klarify_data;

-- Records a test result. Autonomous, so results survive the ROLLBACK at the end of each test.
-- PASS when the actual result starts with the expected result (e.g. 'ORA-20001').
CREATE OR REPLACE PROCEDURE tst_record (
  p_test_id     IN test_log.test_id%TYPE,
  p_object      IN test_log.object_name%TYPE,
  p_type        IN test_log.test_type%TYPE,
  p_description IN test_log.description%TYPE,
  p_expected    IN test_log.expected%TYPE,
  p_actual      IN VARCHAR2
) IS
  PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
  DELETE FROM test_log WHERE test_id = p_test_id;
  INSERT INTO test_log (test_id, object_name, test_type, description, expected, actual, result)
  VALUES (p_test_id, p_object, p_type, p_description, p_expected, SUBSTR(p_actual, 1, 400),
          CASE WHEN p_actual LIKE p_expected || '%' THEN 'PASS' ELSE 'FAIL' END);
  COMMIT;
END tst_record;
/
SHOW ERRORS PROCEDURE tst_record

-- Looks up a test user's id by username
CREATE OR REPLACE FUNCTION tst_user_id (p_username IN users.username%TYPE)
RETURN users.user_id%TYPE IS
  v_id users.user_id%TYPE;
BEGIN
  SELECT user_id INTO v_id FROM users WHERE username = p_username;
  RETURN v_id;
END tst_user_id;
/
SHOW ERRORS FUNCTION tst_user_id

SHOW CON_NAME
