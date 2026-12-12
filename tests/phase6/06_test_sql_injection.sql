/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 06_test_sql_injection.sql - SQL injection attempts fail
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- ===== 1. Unsafe code for comparison: input pasted into the SQL text =====
DECLARE
  v_input VARCHAR2(100) := 'zzz'' OR ''1''=''1'' --';
  v_sql   VARCHAR2(400);
  v_rows  PLS_INTEGER;
BEGIN
  v_sql := 'SELECT COUNT(*) FROM vw_clip_details WHERE current_text LIKE ''%' || v_input || '%''';
  DBMS_OUTPUT.PUT_LINE('SQL built  : ' || v_sql);
  EXECUTE IMMEDIATE v_sql INTO v_rows;
  DBMS_OUTPUT.PUT_LINE('Rows found : ' || v_rows || '   <- injection returns every clip');
END;
/

-- ===== 2. Safe procedure, called by a contributor =====
CONNECT yves_contrib/&&lab_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW USER
SET SERVEROUTPUT ON
VARIABLE v_rows NUMBER

-- Normal search
EXEC yves_admin.prc_search_clips('amahoro', 'CLIP_CODE', 5, :v_rows)
PRINT v_rows

-- The same injection text is only a search value (bind variable): 0 rows
EXEC yves_admin.prc_search_clips('zzz'' OR ''1''=''1'' --', 'CLIP_CODE', 5, :v_rows)
PRINT v_rows

-- Injection through the sort column: rejected (expect ORA-20103)
EXEC yves_admin.prc_search_clips('amahoro', 'clip_code; DROP TABLE clips', 5, :v_rows)
EXEC yves_admin.prc_search_clips('amahoro', 'clip_code, (SELECT password FROM users)', 5, :v_rows)
EXEC yves_admin.prc_search_clips('amahoro', 'file_name', 5, :v_rows)

-- The data is intact
CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SELECT COUNT(*) AS clips FROM clips;

SHOW CON_NAME
SHOW USER
