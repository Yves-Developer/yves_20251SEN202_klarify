/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 04_view_queries.sql - query each view
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- 1. Reporting view
COLUMN clip_code    FORMAT A12
COLUMN status       FORMAT A12
COLUMN assigned_to  FORMAT A10
COLUMN current_text FORMAT A60
SELECT clip_code, session_no, status, assigned_to, version_count,
       SUBSTR(current_text, 1, 60) AS current_text
FROM   vw_clip_details
WHERE  version_count > 0
ORDER  BY clip_id
FETCH FIRST 10 ROWS ONLY;

-- 2. Summary view
SELECT * FROM vw_session_progress ORDER BY session_no;

-- 3. Read-only view
COLUMN file_name     FORMAT A15
COLUMN verified_text FORMAT A70
SELECT clip_code, file_name, speaker_code, SUBSTR(verified_text, 1, 70) AS verified_text
FROM   vw_approved_dataset
ORDER  BY clip_code
FETCH FIRST 10 ROWS ONLY;

SELECT COUNT(*) AS approved_clips FROM vw_approved_dataset;

SHOW CON_NAME
SHOW USER
