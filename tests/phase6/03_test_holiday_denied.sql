/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 03_test_holiday_denied.sql - changes on a public holiday are denied
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Holidays of the upcoming month (today to the end of next month); December runs into January
COLUMN holiday      FORMAT A18
COLUMN holiday_name FORMAT A30
WITH win AS (SELECT TRUNC(pkg_dml_audit.get_check_date) AS d1,
                    LAST_DAY(ADD_MONTHS(TRUNC(pkg_dml_audit.get_check_date), 1)) AS d2
             FROM dual),
     cal AS (SELECT h.holiday_name,
                    NVL(h.holiday_date,
                        TO_DATE(y.yr * 10000 + h.holiday_month * 100 + h.holiday_day, 'YYYYMMDD')) AS hdate
             FROM   holidays h
             CROSS  JOIN (SELECT EXTRACT(YEAR FROM d1) + LEVEL - 1 AS yr FROM win CONNECT BY LEVEL <= 2) y
             WHERE  h.holiday_date IS NULL OR y.yr = (SELECT EXTRACT(YEAR FROM d1) FROM win))
SELECT TO_CHAR(c.hdate, 'DY DD-MON-YYYY') AS holiday, c.holiday_name
FROM   cal c, win w
WHERE  c.hdate BETWEEN w.d1 AND w.d2
ORDER  BY c.hdate;

-- The rule for some test dates
COLUMN test_date FORMAT A18
COLUMN rule      FORMAT A70
SELECT TO_CHAR(d, 'DY DD-MON-YYYY') AS test_date, NVL(fn_check_day(d), 'allowed') AS rule
FROM  (SELECT DATE '2026-12-11' AS d FROM dual UNION ALL
       SELECT DATE '2026-12-19' FROM dual UNION ALL
       SELECT DATE '2026-12-25' FROM dual UNION ALL
       SELECT DATE '2026-12-26' FROM dual UNION ALL
       SELECT DATE '2027-01-02' FROM dual UNION ALL
       SELECT DATE '2027-01-03' FROM dual)
ORDER  BY d;

-- Audit rows written from here on
COLUMN start_id NEW_VALUE start_id NOPRINT
SELECT NVL(MAX(audit_id), 0) AS start_id FROM dml_audit_log;
SET VERIFY OFF

-- 1. Saturday 26 December 2026 is Boxing Day: denied, although it is a weekend
EXEC pkg_dml_audit.set_test_date(DATE '2026-12-26')
INSERT INTO error_types (code, name) VALUES ('TEST', 'Test type');

-- 2. Saturday 2 January 2027 (next year): denied
EXEC pkg_dml_audit.set_test_date(DATE '2027-01-02')
INSERT INTO error_types (code, name) VALUES ('TEST', 'Test type');

-- 3. Saturday 19 December 2026 is not a holiday: allowed (then rolled back)
EXEC pkg_dml_audit.set_test_date(DATE '2026-12-19')
INSERT INTO error_types (code, name) VALUES ('TEST', 'Test type');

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
