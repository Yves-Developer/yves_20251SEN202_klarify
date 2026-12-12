/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 02_fn_check_day.sql - is a date a weekday or a public holiday?
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Returns NULL when changes are allowed on p_date, otherwise the reason they are not.
-- Holidays are read only for the upcoming month: from p_date to the last day of the next month.
-- Fixed holidays become a date in this year and next year, so a window from December
-- into January still finds New Year's Day of the next year.
CREATE OR REPLACE FUNCTION fn_check_day (
  p_date IN DATE
) RETURN VARCHAR2 IS
  v_day        DATE := TRUNC(p_date);
  v_window_end DATE := LAST_DAY(ADD_MONTHS(TRUNC(p_date), 1));
  v_year       PLS_INTEGER := EXTRACT(YEAR FROM TRUNC(p_date));
  v_day_name   VARCHAR2(3);
  CURSOR cur_upcoming_holidays IS
    SELECT holiday_date, holiday_name
    FROM  (SELECT h.holiday_name,
                  NVL(h.holiday_date,
                      TO_DATE(y.yr * 10000 + h.holiday_month * 100 + h.holiday_day, 'YYYYMMDD')) AS holiday_date
           FROM   holidays h
           CROSS  JOIN (SELECT v_year AS yr FROM dual UNION ALL SELECT v_year + 1 FROM dual) y
           WHERE  h.holiday_date IS NULL OR y.yr = v_year)   -- movable rows only once
    WHERE  holiday_date BETWEEN v_day AND v_window_end;
BEGIN
  IF p_date IS NULL THEN
    RAISE_APPLICATION_ERROR(-20009, 'The date to check is empty');
  END IF;

  FOR h IN cur_upcoming_holidays LOOP
    IF h.holiday_date = v_day THEN
      RETURN TO_CHAR(v_day, 'fmDay DD-Mon-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH')
             || ' is a public holiday (' || h.holiday_name || ')';
    END IF;
  END LOOP;

  -- English day names, whatever the session language
  v_day_name := TO_CHAR(v_day, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH');
  IF v_day_name NOT IN ('SAT', 'SUN') THEN
    RETURN TO_CHAR(v_day, 'fmDay DD-Mon-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH') || ' is a weekday';
  END IF;

  RETURN NULL;
END fn_check_day;
/

SHOW ERRORS FUNCTION fn_check_day
