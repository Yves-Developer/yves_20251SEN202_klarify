/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 06_clean.sql - clean the staging data and record each step
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Cleaned copy of the raw lines (text columns plus converted columns)
CREATE TABLE stg_tts_clean (
  line_no        NUMBER(6),
  raw_line       VARCHAR2(4000),
  clip_code      VARCHAR2(100),
  raw_text       VARCHAR2(4000),
  original_text  VARCHAR2(4000),
  session_no     NUMBER(3),
  sentence_no    NUMBER(4),
  file_name      VARCHAR2(100)
) TABLESPACE klarify_data;

-- Log of rows changed by each cleaning step
CREATE TABLE stg_clean_log (
  step_no       NUMBER(2),
  step_name     VARCHAR2(60),
  rows_changed  NUMBER(6),
  note          VARCHAR2(200)
) TABLESPACE klarify_data;

DECLARE
  PROCEDURE log_step (p_no NUMBER, p_name VARCHAR2, p_rows NUMBER, p_note VARCHAR2) IS
  BEGIN
    INSERT INTO stg_clean_log VALUES (p_no, p_name, p_rows, p_note);
  END;
BEGIN
  -- 1. Copy the raw lines
  INSERT INTO stg_tts_clean (line_no, raw_line)
  SELECT line_no, raw_line FROM stg_tts_raw;
  log_step(1, 'Copy raw lines', SQL%ROWCOUNT, 'All lines from the staging table');

  -- 2. Trim spaces at both ends of each line
  UPDATE stg_tts_clean SET raw_line = TRIM(raw_line)
  WHERE  raw_line <> TRIM(raw_line);
  log_step(2, 'Trim line spaces', SQL%ROWCOUNT, 'Leading or trailing spaces removed');

  -- 3. Split each line into clip code and text
  UPDATE stg_tts_clean
  SET    clip_code = SUBSTR(raw_line, 1, INSTR(raw_line, ' ') - 1),
         raw_text  = SUBSTR(raw_line, INSTR(raw_line, ' ') + 1);
  log_step(3, 'Split code and text', SQL%ROWCOUNT, 'Code before the first space, text after it');

  -- 4. Standardise spelling variants of the clip code (case, hyphens)
  UPDATE stg_tts_clean SET clip_code = UPPER(REPLACE(clip_code, '-', '_'))
  WHERE  clip_code <> UPPER(REPLACE(clip_code, '-', '_'));
  log_step(4, 'Standardise clip code', SQL%ROWCOUNT, 'Variants such as tts_1_3 or TTS-1-3');

  -- 5. Remove the quotes around the text
  UPDATE stg_tts_clean SET original_text = REGEXP_REPLACE(raw_text, '^"(.*)"$', '\1');
  log_step(5, 'Remove quotes', SQL%ROWCOUNT, 'Surrounding double quotes removed');

  -- 6. Trim spaces inside the quotes
  UPDATE stg_tts_clean SET original_text = TRIM(original_text)
  WHERE  original_text <> TRIM(original_text);
  log_step(6, 'Trim text spaces', SQL%ROWCOUNT, 'Inner double spaces are kept for review');

  -- 7. Convert session and sentence numbers from text to NUMBER
  UPDATE stg_tts_clean
  SET    session_no  = TO_NUMBER(REGEXP_SUBSTR(clip_code, '[0-9]+', 1, 1)),
         sentence_no = TO_NUMBER(REGEXP_SUBSTR(clip_code, '[0-9]+', 1, 2))
  WHERE  REGEXP_LIKE(clip_code, '^TTS_[0-9]+_[0-9]+$');
  log_step(7, 'Convert numbers', SQL%ROWCOUNT, 'Text to NUMBER for valid codes');

  -- 8. Build the audio file name
  UPDATE stg_tts_clean
  SET    file_name = 'TTS ' || session_no || '_' || sentence_no || '.wav'
  WHERE  session_no IS NOT NULL;
  log_step(8, 'Build file names', SQL%ROWCOUNT, 'Format TTS n_n.wav');

  -- 9. Remove duplicate clips (same clip code), keeping the first line
  DELETE FROM stg_tts_clean
  WHERE  ROWID NOT IN (SELECT MIN(ROWID) FROM stg_tts_clean GROUP BY clip_code);
  log_step(9, 'Remove duplicate clips', SQL%ROWCOUNT, 'Same clip code on two lines');

  -- 10. Remove lines that could not be parsed
  DELETE FROM stg_tts_clean WHERE session_no IS NULL OR original_text IS NULL;
  log_step(10, 'Remove invalid lines', SQL%ROWCOUNT, 'Code or text missing');

  COMMIT;
END;
/

-- 11. Convert dataset dates from text to DATE, and standardise gender
ALTER TABLE stg_dataset_info ADD (date_value DATE);

DECLARE
  v_rows NUMBER;
BEGIN
  UPDATE stg_dataset_info
  SET    date_value = TO_DATE(info_value, 'YYYY-MM-DD')
  WHERE  info_key IN ('source_updated_on', 'collected_on');
  v_rows := SQL%ROWCOUNT;
  INSERT INTO stg_clean_log VALUES (11, 'Convert dates', v_rows, 'Text YYYY-MM-DD to DATE');

  UPDATE stg_dataset_info SET info_value = UPPER(info_value)
  WHERE  info_key = 'speaker_gender' AND info_value <> UPPER(info_value);
  v_rows := SQL%ROWCOUNT;
  INSERT INTO stg_clean_log VALUES (12, 'Standardise gender', v_rows, 'female to FEMALE');
  COMMIT;
END;
/

-- Cleaning log
COLUMN step_name FORMAT A24
COLUMN note      FORMAT A45
SELECT step_no, step_name, rows_changed, note
FROM   stg_clean_log
ORDER  BY step_no;

-- Facts kept on purpose (not changed)
SELECT COUNT(*) AS rows_with_double_spaces
FROM   stg_tts_clean
WHERE  INSTR(original_text, '  ') > 0;

SELECT COUNT(*) AS sentences_used_twice
FROM  (SELECT original_text FROM stg_tts_clean
       GROUP BY original_text HAVING COUNT(*) > 1);

SELECT COUNT(*) AS clean_rows FROM stg_tts_clean;

SHOW CON_NAME
SHOW USER
