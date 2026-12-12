/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 05_daily_corrections.sql
  Question   : How many corrections are made each day, compared with the day before?
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- LAG gives the previous day's count, so the change from one day to the next is visible
COLUMN day FORMAT A10
SELECT TO_CHAR(day, 'YYYY-MM-DD')                         AS day,
       corrections,
       LAG(corrections) OVER (ORDER BY day)               AS previous_day,
       corrections - LAG(corrections) OVER (ORDER BY day) AS change,
       SUM(corrections) OVER (ORDER BY day)               AS running_total
FROM  (SELECT TRUNC(created_at) AS day, COUNT(*) AS corrections
       FROM   transcript_versions
       GROUP  BY TRUNC(created_at))
ORDER  BY day;

SHOW CON_NAME
