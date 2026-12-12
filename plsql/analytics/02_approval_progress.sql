/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 02_approval_progress.sql
  Question   : How does the share of approved clips grow across the recording sessions?
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Running totals (SUM ... OVER ORDER BY) show how much of the dataset is verified so far
SELECT session_no,
       total_clips,
       approved,
       SUM(total_clips) OVER (ORDER BY session_no)                AS running_clips,
       SUM(approved)    OVER (ORDER BY session_no)                AS running_approved,
       ROUND(100 * SUM(approved) OVER (ORDER BY session_no)
                 / SUM(total_clips) OVER (), 2)                   AS pct_of_dataset
FROM   vw_session_progress
ORDER  BY session_no;

SHOW CON_NAME
