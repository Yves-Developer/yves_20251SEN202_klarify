/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 02_fn_normalize_text.sql - calculation: clean a corrected text
*/

SET ECHO ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Collapses repeated spaces, capitalises the first letter and ends the text with a full stop
CREATE OR REPLACE FUNCTION fn_normalize_text (
  p_text IN transcript_versions.corrected_text%TYPE
) RETURN transcript_versions.corrected_text%TYPE
DETERMINISTIC
IS
  v_text transcript_versions.corrected_text%TYPE;
BEGIN
  IF TRIM(p_text) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20009, 'The text is empty');
  END IF;

  v_text := REGEXP_REPLACE(TRIM(p_text), ' {2,}', ' ');
  v_text := UPPER(SUBSTR(v_text, 1, 1)) || SUBSTR(v_text, 2);

  IF SUBSTR(v_text, -1) NOT IN ('.', '?', '!') THEN
    v_text := v_text || '.';   -- raises VALUE_ERROR if the text is already full
  END IF;

  RETURN v_text;
EXCEPTION
  WHEN VALUE_ERROR THEN
    RAISE_APPLICATION_ERROR(-20009, 'The text is too long to save after cleaning');
END fn_normalize_text;
/

SHOW ERRORS FUNCTION fn_normalize_text
