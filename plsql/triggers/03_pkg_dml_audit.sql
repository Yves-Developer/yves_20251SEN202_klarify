/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 03_pkg_dml_audit.sql - rule check, audit logging and test clock
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/yves@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

CREATE OR REPLACE PACKAGE pkg_dml_audit AS

  c_max_clip_deletes CONSTANT PLS_INTEGER := 100;   -- largest DELETE on CLIPS in one statement

  e_dml_not_allowed  EXCEPTION;  PRAGMA EXCEPTION_INIT(e_dml_not_allowed, -20101);
  e_bulk_delete      EXCEPTION;  PRAGMA EXCEPTION_INIT(e_bulk_delete,     -20102);

  -- Test clock: simulates another date in this session only (never granted to other users)
  PROCEDURE set_test_date (p_date IN DATE);
  PROCEDURE clear_test_date;
  FUNCTION  get_check_date RETURN DATE;

  -- Called by the triggers: denies and logs, or logs the allowed attempt
  PROCEDURE check_rule (
    p_table       IN dml_audit_log.table_name%TYPE,
    p_operation   IN dml_audit_log.operation%TYPE,
    p_log_allowed IN BOOLEAN DEFAULT TRUE
  );

  PROCEDURE log_allowed (
    p_table     IN dml_audit_log.table_name%TYPE,
    p_operation IN dml_audit_log.operation%TYPE,
    p_rows      IN dml_audit_log.rows_affected%TYPE,
    p_message   IN dml_audit_log.message%TYPE
  );

  -- Logs a denied attempt (kept after the rollback) and raises the error
  PROCEDURE deny (
    p_table     IN dml_audit_log.table_name%TYPE,
    p_operation IN dml_audit_log.operation%TYPE,
    p_rows      IN dml_audit_log.rows_affected%TYPE,
    p_code      IN PLS_INTEGER,
    p_message   IN dml_audit_log.message%TYPE
  );

END pkg_dml_audit;
/
SHOW ERRORS PACKAGE pkg_dml_audit

CREATE OR REPLACE PACKAGE BODY pkg_dml_audit AS

  g_test_date DATE;

  PROCEDURE set_test_date (p_date IN DATE) IS
  BEGIN
    g_test_date := p_date;
  END set_test_date;

  PROCEDURE clear_test_date IS
  BEGIN
    g_test_date := NULL;
  END clear_test_date;

  -- The rule follows Rwanda time (the database server runs on UTC)
  FUNCTION get_check_date RETURN DATE IS
  BEGIN
    RETURN NVL(g_test_date, CAST(SYSTIMESTAMP AT TIME ZONE 'Africa/Kigali' AS DATE));
  END get_check_date;

  -- Private: one audit row; the caller decides the transaction
  PROCEDURE write_row (
    p_table     IN dml_audit_log.table_name%TYPE,
    p_operation IN dml_audit_log.operation%TYPE,
    p_result    IN dml_audit_log.result%TYPE,
    p_rows      IN dml_audit_log.rows_affected%TYPE,
    p_message   IN dml_audit_log.message%TYPE
  ) IS
  BEGIN
    INSERT INTO dml_audit_log (db_user, os_user, check_date, table_name, operation,
                               result, rows_affected, message)
    VALUES (SYS_CONTEXT('USERENV', 'SESSION_USER'), SYS_CONTEXT('USERENV', 'OS_USER'),
            get_check_date, p_table, p_operation, p_result, p_rows, SUBSTR(p_message, 1, 400));
  END write_row;

  -- Private: autonomous, so the row is kept when the denied statement is rolled back
  PROCEDURE write_denied_row (
    p_table     IN dml_audit_log.table_name%TYPE,
    p_operation IN dml_audit_log.operation%TYPE,
    p_rows      IN dml_audit_log.rows_affected%TYPE,
    p_message   IN dml_audit_log.message%TYPE
  ) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
  BEGIN
    write_row(p_table, p_operation, 'DENIED', p_rows, p_message);
    COMMIT;
  END write_denied_row;

  -- Allowed rows share the caller's transaction: if the change is rolled back, so is its row
  PROCEDURE log_allowed (
    p_table     IN dml_audit_log.table_name%TYPE,
    p_operation IN dml_audit_log.operation%TYPE,
    p_rows      IN dml_audit_log.rows_affected%TYPE,
    p_message   IN dml_audit_log.message%TYPE
  ) IS
  BEGIN
    write_row(p_table, p_operation, 'ALLOWED', p_rows, p_message);
  END log_allowed;

  PROCEDURE deny (
    p_table     IN dml_audit_log.table_name%TYPE,
    p_operation IN dml_audit_log.operation%TYPE,
    p_rows      IN dml_audit_log.rows_affected%TYPE,
    p_code      IN PLS_INTEGER,
    p_message   IN dml_audit_log.message%TYPE
  ) IS
  BEGIN
    write_denied_row(p_table, p_operation, p_rows, p_message);
    RAISE_APPLICATION_ERROR(p_code, p_message);
  END deny;

  PROCEDURE check_rule (
    p_table       IN dml_audit_log.table_name%TYPE,
    p_operation   IN dml_audit_log.operation%TYPE,
    p_log_allowed IN BOOLEAN DEFAULT TRUE
  ) IS
    v_reason VARCHAR2(200) := fn_check_day(get_check_date);
  BEGIN
    IF v_reason IS NOT NULL THEN
      deny(p_table, p_operation, NULL, -20101,
           p_operation || ' on ' || p_table || ' is not allowed: ' || v_reason
           || '. Changes are allowed only on weekends that are not public holidays.');
    ELSIF p_log_allowed THEN
      log_allowed(p_table, p_operation, NULL, 'Allowed: '
        || TO_CHAR(get_check_date, 'fmDay DD-Mon-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH') || ' is a weekend day');
    END IF;
  END check_rule;

END pkg_dml_audit;
/
SHOW ERRORS PACKAGE BODY pkg_dml_audit
