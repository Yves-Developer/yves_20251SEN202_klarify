/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 01_joins.sql - queries that join several tables
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- 1. Inner join: corrected clips with the editor and the error type
COLUMN clip_code   FORMAT A12
COLUMN edited_by   FORMAT A10
COLUMN error_type  FORMAT A14
COLUMN new_text    FORMAT A60
SELECT c.clip_code, v.version_no, u.username AS edited_by, e.code AS error_type,
       SUBSTR(v.corrected_text, 1, 60) AS new_text
FROM   clips c
JOIN   transcripts t          ON t.clip_id       = c.clip_id
JOIN   transcript_versions v  ON v.transcript_id = t.transcript_id
JOIN   users u                ON u.user_id       = v.edited_by
LEFT JOIN error_types e       ON e.error_type_id = v.error_type_id
WHERE  e.code = 'SPACING'
ORDER  BY c.clip_id
FETCH FIRST 10 ROWS ONLY;

-- 2. Left join: users and the number of reviews they made (0 for non-reviewers)
COLUMN username FORMAT A12
COLUMN role     FORMAT A12
SELECT u.username, u.role, COUNT(r.review_id) AS reviews_made
FROM   users u
LEFT JOIN reviews r ON r.reviewer_id = u.user_id
GROUP  BY u.username, u.role
ORDER  BY u.role, u.username;

-- 3. Join through five tables: open flags with clip, session, speaker and reporter
COLUMN reason      FORMAT A35
COLUMN flagged_by  FORMAT A10
SELECT c.clip_code, s.session_no, sp.speaker_code, u.username AS flagged_by,
       e.code AS error_type, f.reason
FROM   flags f
JOIN   clips c              ON c.clip_id       = f.clip_id
JOIN   recording_sessions s ON s.session_id    = c.session_id
JOIN   speakers sp          ON sp.speaker_id   = s.speaker_id
JOIN   users u              ON u.user_id       = f.flagged_by
JOIN   error_types e        ON e.error_type_id = f.error_type_id
WHERE  f.status = 'OPEN'
ORDER  BY c.clip_id;

SHOW CON_NAME
SHOW USER
