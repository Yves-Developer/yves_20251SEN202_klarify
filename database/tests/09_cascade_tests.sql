/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 09_cascade_tests.sql - show ON DELETE CASCADE, SET NULL and NO ACTION
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET VERIFY OFF

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Test clip: the first clip that has a corrected version and reviews
COLUMN test_clip NEW_VALUE test_clip
SELECT MIN(t.clip_id) AS test_clip
FROM   transcripts t
JOIN   transcript_versions v ON v.transcript_id = t.transcript_id
JOIN   reviews r             ON r.version_id    = v.version_id;

-- ===== 1. ON DELETE CASCADE =====
-- clips -> transcripts -> transcript_versions -> reviews
SELECT (SELECT COUNT(*) FROM transcripts WHERE clip_id = &test_clip) AS transcripts,
       (SELECT COUNT(*) FROM transcript_versions v JOIN transcripts t
               ON t.transcript_id = v.transcript_id WHERE t.clip_id = &test_clip) AS versions,
       (SELECT COUNT(*) FROM reviews r JOIN transcript_versions v ON v.version_id = r.version_id
               JOIN transcripts t ON t.transcript_id = v.transcript_id
               WHERE t.clip_id = &test_clip) AS reviews
FROM   dual;

DELETE FROM clips WHERE clip_id = &test_clip;

-- Child rows were deleted with the clip
SELECT (SELECT COUNT(*) FROM transcripts WHERE clip_id = &test_clip) AS transcripts,
       (SELECT COUNT(*) FROM transcript_versions v
               WHERE NOT EXISTS (SELECT 1 FROM transcripts t
                                 WHERE t.transcript_id = v.transcript_id)) AS orphan_versions,
       (SELECT COUNT(*) FROM reviews r
               WHERE NOT EXISTS (SELECT 1 FROM transcript_versions v
                                 WHERE v.version_id = r.version_id)) AS orphan_reviews
FROM   dual;

-- ===== 2. ON DELETE SET NULL =====
-- users -> clips.assigned_to (contrib08 holds pending clips only)
SELECT COUNT(*) AS clips_assigned_to_contrib08
FROM   clips
WHERE  assigned_to = (SELECT user_id FROM users WHERE username = 'contrib08');

COLUMN contrib08_id NEW_VALUE contrib08_id
SELECT user_id AS contrib08_id FROM users WHERE username = 'contrib08';

DELETE FROM users WHERE username = 'contrib08';

-- The clips stay, but assigned_to is now NULL
SELECT COUNT(*) AS clips_still_assigned
FROM   clips
WHERE  assigned_to = &contrib08_id;

SELECT COUNT(*) AS same_clips_now_unassigned
FROM   clips
WHERE  status = 'PENDING' AND MOD(clip_id, 50) = 1 AND assigned_to IS NULL;

-- ===== 3. NO ACTION =====
-- recording_sessions -> clips: a session with clips cannot be deleted (expect ORA-02292)
DELETE FROM recording_sessions WHERE session_no = 1;

-- users -> reviews: a reviewer with reviews cannot be deleted (expect ORA-02292)
DELETE FROM users WHERE username = 'rev01';

-- Undo all test changes
ROLLBACK;

SELECT COUNT(*) AS clips_after_rollback FROM clips;

SHOW CON_NAME
SHOW USER
