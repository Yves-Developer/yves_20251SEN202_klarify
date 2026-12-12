/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 06_prc_search_clips.sql - transcript search with safe dynamic SQL
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- The sort column is chosen by the user, and ORDER BY cannot take a bind variable,
-- so the query is dynamic. Protection against SQL injection:
--   1. the search text is a bind variable (:search), never part of the SQL text;
--   2. the sort column passes DBMS_ASSERT.SIMPLE_SQL_NAME and an allow-list.
CREATE OR REPLACE PROCEDURE prc_search_clips (
  p_text        IN  VARCHAR2,
  p_sort_column IN  VARCHAR2 DEFAULT 'CLIP_CODE',
  p_max_rows    IN  PLS_INTEGER DEFAULT 10,
  p_rows_found  OUT PLS_INTEGER
) IS
  v_sort  VARCHAR2(30);
  v_sql   VARCHAR2(500);
  v_cur   SYS_REFCURSOR;
  v_code  vw_clip_details.clip_code%TYPE;
  v_text  vw_clip_details.current_text%TYPE;
BEGIN
  IF TRIM(p_text) IS NULL OR LENGTH(p_text) > 100 THEN
    RAISE_APPLICATION_ERROR(-20009, 'Search text must have 1 to 100 characters');
  END IF;
  IF p_max_rows IS NULL OR p_max_rows NOT BETWEEN 1 AND 100 THEN
    RAISE_APPLICATION_ERROR(-20009, 'Maximum rows must be between 1 and 100');
  END IF;

  BEGIN
    v_sort := UPPER(DBMS_ASSERT.SIMPLE_SQL_NAME(TRIM(p_sort_column)));
  EXCEPTION
    WHEN OTHERS THEN   -- ORA-44003: not a simple SQL name
      RAISE_APPLICATION_ERROR(-20103, 'Invalid sort column: ' || SUBSTR(p_sort_column, 1, 40));
  END;
  IF v_sort NOT IN ('CLIP_CODE', 'SESSION_NO', 'STATUS') THEN
    RAISE_APPLICATION_ERROR(-20103, 'Sort column must be CLIP_CODE, SESSION_NO or STATUS');
  END IF;

  v_sql := 'SELECT clip_code, current_text FROM vw_clip_details'
        || ' WHERE INSTR(LOWER(current_text), LOWER(:search)) > 0'
        || ' ORDER BY ' || v_sort || ', clip_code';

  p_rows_found := 0;
  OPEN v_cur FOR v_sql USING p_text;
  LOOP
    FETCH v_cur INTO v_code, v_text;
    EXIT WHEN v_cur%NOTFOUND;
    p_rows_found := p_rows_found + 1;
    IF p_rows_found <= p_max_rows THEN
      DBMS_OUTPUT.PUT_LINE(RPAD(v_code, 12) || SUBSTR(v_text, 1, 80));
    END IF;
  END LOOP;
  CLOSE v_cur;

EXCEPTION
  WHEN OTHERS THEN
    IF v_cur%ISOPEN THEN
      CLOSE v_cur;
    END IF;
    RAISE;
END prc_search_clips;
/
SHOW ERRORS PROCEDURE prc_search_clips

SHOW CON_NAME
