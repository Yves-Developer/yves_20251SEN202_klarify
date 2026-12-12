/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 01_reviewer_workload.sql
  Question   : Which reviewers do the most work, and how often do they reject?
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- RANK orders reviewers by workload; RATIO_TO_REPORT gives each reviewer's share of all reviews
COLUMN reviewer FORMAT A10
SELECT u.username                                                 AS reviewer,
       COUNT(*)                                                   AS reviews,
       SUM(CASE WHEN r.decision = 'REJECTED' THEN 1 ELSE 0 END)   AS rejected,
       ROUND(100 * SUM(CASE WHEN r.decision = 'REJECTED' THEN 1 ELSE 0 END) / COUNT(*), 1) AS reject_pct,
       ROUND(100 * RATIO_TO_REPORT(COUNT(*)) OVER (), 1)          AS share_pct,
       RANK() OVER (ORDER BY COUNT(*) DESC)                       AS workload_rank
FROM   reviews r
JOIN   users u ON u.user_id = r.reviewer_id
GROUP  BY u.username
ORDER  BY workload_rank, reviewer;

SHOW CON_NAME
