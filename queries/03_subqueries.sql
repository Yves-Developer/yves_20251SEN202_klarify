/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 03_subqueries.sql - queries with subqueries
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- 1. Scalar subquery: how many texts are longer than the average text
SELECT COUNT(*) AS longer_than_average
FROM   transcripts
WHERE  LENGTH(original_text) > (SELECT AVG(LENGTH(original_text)) FROM transcripts);

-- 2. IN subquery: sentences recorded more than once
SELECT t.original_text, COUNT(*) AS times_recorded
FROM   transcripts t
WHERE  t.original_text IN (SELECT original_text FROM transcripts
                           GROUP BY original_text HAVING COUNT(*) > 1)
GROUP  BY t.original_text
ORDER  BY times_recorded DESC, t.original_text
FETCH FIRST 10 ROWS ONLY;

-- 3. NOT EXISTS: contributors who have not edited any transcript yet
COLUMN username FORMAT A10
SELECT u.username, u.role
FROM   users u
WHERE  u.role = 'CONTRIBUTOR'
AND    NOT EXISTS (SELECT 1 FROM transcript_versions v WHERE v.edited_by = u.user_id);

-- 4. Correlated subquery: clips that needed a second version
SELECT c.clip_code, c.status
FROM   clips c
WHERE  (SELECT MAX(v.version_no)
        FROM   transcripts t
        JOIN   transcript_versions v ON v.transcript_id = t.transcript_id
        WHERE  t.clip_id = c.clip_id) = 2
ORDER  BY c.clip_id
FETCH FIRST 10 ROWS ONLY;

SHOW CON_NAME
SHOW USER
