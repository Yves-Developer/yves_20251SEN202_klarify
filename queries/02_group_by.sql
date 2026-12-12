/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 02_group_by.sql - summary queries with GROUP BY
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- 1. Clips per status
SELECT status, COUNT(*) AS clips
FROM   clips
GROUP  BY status
ORDER  BY clips DESC;

-- 2. Review decisions per reviewer
COLUMN reviewer FORMAT A10
SELECT u.username AS reviewer,
       SUM(CASE WHEN r.decision = 'APPROVED' THEN 1 ELSE 0 END) AS approved,
       SUM(CASE WHEN r.decision = 'REJECTED' THEN 1 ELSE 0 END) AS rejected,
       COUNT(*) AS total
FROM   reviews r
JOIN   users u ON u.user_id = r.reviewer_id
GROUP  BY u.username
ORDER  BY u.username;

-- 3. Sessions with more than 250 clips (GROUP BY with HAVING)
SELECT s.session_no, COUNT(*) AS clips,
       ROUND(AVG(LENGTH(t.original_text)), 1) AS avg_text_length
FROM   recording_sessions s
JOIN   clips c       ON c.session_id = s.session_id
JOIN   transcripts t ON t.clip_id    = c.clip_id
GROUP  BY s.session_no
HAVING COUNT(*) > 250
ORDER  BY s.session_no;

-- 4. Corrections per error type
COLUMN error_type FORMAT A14
SELECT e.code AS error_type, COUNT(v.version_id) AS versions
FROM   error_types e
LEFT JOIN transcript_versions v ON v.error_type_id = e.error_type_id
GROUP  BY e.code
ORDER  BY versions DESC;

SHOW CON_NAME
SHOW USER
