/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 03_missing_sentences.sql
  Question   : Which sentence numbers are missing in each recording session?
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- LAG compares each clip with the previous clip of the same session (0 before the first clip);
-- a jump of more than 1 means that sentence numbers are missing
COLUMN missing_numbers FORMAT A75
WITH ordered AS (
  SELECT s.session_no,
         c.sentence_no,
         LAG(c.sentence_no, 1, 0) OVER (PARTITION BY s.session_no ORDER BY c.sentence_no) AS prev_no
  FROM   clips c
  JOIN   recording_sessions s ON s.session_id = c.session_id
)
SELECT session_no,
       COUNT(*)                         AS gaps,
       SUM(sentence_no - prev_no - 1)   AS missing_sentences,
       LISTAGG(CASE WHEN sentence_no - prev_no = 2 THEN TO_CHAR(prev_no + 1)
                    ELSE (prev_no + 1) || '-' || (sentence_no - 1) END, ', ')
         WITHIN GROUP (ORDER BY sentence_no) AS missing_numbers
FROM   ordered
WHERE  sentence_no - prev_no > 1
GROUP  BY session_no
ORDER  BY missing_sentences DESC, session_no;

SHOW CON_NAME
