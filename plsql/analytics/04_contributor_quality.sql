/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 04_contributor_quality.sql
  Question   : Which contributors have the highest approval rate?
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- A version counts as approved when it has two approvals (rule 1).
-- DENSE_RANK ranks contributors by approval rate; NTILE(4) splits them into quartiles.
COLUMN contributor FORMAT A12
WITH version_result AS (
  SELECT v.version_id,
         v.edited_by,
         CASE WHEN COUNT(DISTINCT CASE WHEN r.decision = 'APPROVED' THEN r.reviewer_id END) >= 2
              THEN 1 ELSE 0 END                                    AS is_approved,
         MAX(CASE WHEN r.decision = 'REJECTED' THEN 1 ELSE 0 END)  AS is_rejected
  FROM   transcript_versions v
  LEFT JOIN reviews r ON r.version_id = v.version_id
  GROUP  BY v.version_id, v.edited_by
)
SELECT u.username                                       AS contributor,
       COUNT(*)                                         AS versions,
       SUM(is_approved)                                 AS approved,
       SUM(is_rejected)                                 AS rejected,
       ROUND(100 * SUM(is_approved) / COUNT(*), 1)      AS approval_pct,
       DENSE_RANK() OVER (ORDER BY ROUND(100 * SUM(is_approved) / COUNT(*), 1) DESC) AS quality_rank,
       NTILE(4)     OVER (ORDER BY ROUND(100 * SUM(is_approved) / COUNT(*), 1) DESC) AS quartile
FROM   version_result vr
JOIN   users u ON u.user_id = vr.edited_by
GROUP  BY u.username
ORDER  BY quality_rank, contributor;

SHOW CON_NAME
