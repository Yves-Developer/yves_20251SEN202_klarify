/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 07_load_tables.sql - move the clean data into the tables (parents first)
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- ===== Raw data =====

-- 1. DATASET_SOURCES (1 row)
INSERT INTO dataset_sources (source_name, source_url, licence, language_code, creator,
                             recording_note, source_updated_on, collected_on)
SELECT MAX(CASE info_key WHEN 'source_name'       THEN info_value END),
       MAX(CASE info_key WHEN 'source_url'        THEN info_value END),
       MAX(CASE info_key WHEN 'licence'           THEN info_value END),
       MAX(CASE info_key WHEN 'language_code'     THEN info_value END),
       MAX(CASE info_key WHEN 'creator'           THEN info_value END),
       MAX(CASE info_key WHEN 'recording_note'    THEN info_value END),
       MAX(CASE info_key WHEN 'source_updated_on' THEN date_value END),
       MAX(CASE info_key WHEN 'collected_on'      THEN date_value END)
FROM   stg_dataset_info;

-- 2. SPEAKERS (1 row, anonymised)
INSERT INTO speakers (speaker_code, gender, description)
SELECT 'SPK-01',
       MAX(CASE info_key WHEN 'speaker_gender' THEN info_value END),
       MAX(CASE info_key WHEN 'speaker'        THEN info_value END)
FROM   stg_dataset_info;

-- 3. RECORDING_SESSIONS (one row per session number)
INSERT INTO recording_sessions (source_id, speaker_id, session_no)
SELECT (SELECT source_id FROM dataset_sources WHERE source_name = 'mbazaNLP Kinyarwanda TTS'),
       (SELECT speaker_id FROM speakers WHERE speaker_code = 'SPK-01'),
       session_no
FROM  (SELECT DISTINCT session_no FROM stg_tts_clean)
ORDER  BY session_no;

-- 4. CLIPS (one row per clean line)
INSERT INTO clips (session_id, sentence_no, clip_code, file_name)
SELECT s.session_id, c.sentence_no, c.clip_code, c.file_name
FROM   stg_tts_clean c
JOIN   recording_sessions s ON s.session_no = c.session_no
ORDER  BY c.session_no, c.sentence_no;

-- 5. TRANSCRIPTS (one per clip)
INSERT INTO transcripts (clip_id, original_text)
SELECT cl.clip_id, c.original_text
FROM   stg_tts_clean c
JOIN   clips cl ON cl.clip_code = c.clip_code
ORDER  BY cl.clip_id;

COMMIT;

-- ===== Workflow test data =====
-- The raw dataset has no users or reviews. The rows below are generated
-- test data; the corrections are real fixes of the real sentences.

-- 6. ERROR_TYPES
INSERT INTO error_types (code, name, description) VALUES ('SPELLING',       'Spelling',       'A word is spelled wrongly');
INSERT INTO error_types (code, name, description) VALUES ('PUNCTUATION',    'Punctuation',    'Missing or wrong punctuation');
INSERT INTO error_types (code, name, description) VALUES ('CAPITALIZATION', 'Capitalization', 'Missing or wrong capital letters');
INSERT INTO error_types (code, name, description) VALUES ('SPACING',        'Spacing',        'Double or missing spaces');
INSERT INTO error_types (code, name, description) VALUES ('MISMATCH',       'Text mismatch',  'The text does not match the audio');
INSERT INTO error_types (code, name, description) VALUES ('NOISE',          'Audio noise',    'The audio is noisy or unclear');

-- 7. USERS (test accounts: 2 admins, 5 reviewers, 8 contributors)
INSERT INTO users (username, full_name, email, role)
SELECT 'admin0' || LEVEL, 'Test Admin 0' || LEVEL, 'admin0' || LEVEL || '@klarify.test', 'ADMIN'
FROM   dual CONNECT BY LEVEL <= 2;

INSERT INTO users (username, full_name, email, role)
SELECT 'rev0' || LEVEL, 'Test Reviewer 0' || LEVEL, 'rev0' || LEVEL || '@klarify.test', 'REVIEWER'
FROM   dual CONNECT BY LEVEL <= 5;

INSERT INTO users (username, full_name, email, role)
SELECT 'contrib0' || LEVEL, 'Test Contributor 0' || LEVEL, 'contrib0' || LEVEL || '@klarify.test', 'CONTRIBUTOR'
FROM   dual CONNECT BY LEVEL <= 8;

-- 8. TRANSCRIPT_VERSIONS: version 1 for every text with a double space and every 10th clip
INSERT INTO transcript_versions (transcript_id, version_no, corrected_text, edited_by,
                                 error_type_id, change_note, created_at)
SELECT t.transcript_id,
       1,
       UPPER(SUBSTR(REGEXP_REPLACE(t.original_text, ' {2,}', ' '), 1, 1))
         || SUBSTR(REGEXP_REPLACE(t.original_text, ' {2,}', ' '), 2) || '.',
       (SELECT user_id FROM users WHERE username = 'contrib0' || (MOD(t.clip_id, 7) + 1)),
       (SELECT error_type_id FROM error_types
        WHERE  code = CASE WHEN INSTR(t.original_text, '  ') > 0 THEN 'SPACING' ELSE 'PUNCTUATION' END),
       CASE WHEN INSTR(t.original_text, '  ') > 0
            THEN 'Removed double space; added capital letter and full stop'
            ELSE 'Added capital letter and full stop' END,
       TIMESTAMP '2026-12-01 08:00:00' + NUMTODSINTERVAL(t.clip_id * 5, 'MINUTE')
FROM   transcripts t
WHERE  INSTR(t.original_text, '  ') > 0 OR MOD(t.clip_id, 10) = 0;

-- 9. REVIEWS on version 1
--    version_id MOD 8 = 0-3: two approvals; 4-5: one approval; 6-7: one rejection
INSERT INTO reviews (version_id, reviewer_id, decision, reviewed_at)
SELECT v.version_id,
       (SELECT user_id FROM users WHERE username = 'rev0' || (MOD(v.version_id, 5) + 1)),
       'APPROVED',
       v.created_at + INTERVAL '1' HOUR
FROM   transcript_versions v
WHERE  MOD(v.version_id, 8) BETWEEN 0 AND 5;

INSERT INTO reviews (version_id, reviewer_id, decision, reviewed_at)
SELECT v.version_id,
       (SELECT user_id FROM users WHERE username = 'rev0' || (MOD(v.version_id + 1, 5) + 1)),
       'APPROVED',
       v.created_at + INTERVAL '2' HOUR
FROM   transcript_versions v
WHERE  MOD(v.version_id, 8) BETWEEN 0 AND 3;

INSERT INTO reviews (version_id, reviewer_id, decision, comment_text, error_type_id, reviewed_at)
SELECT v.version_id,
       (SELECT user_id FROM users WHERE username = 'rev0' || (MOD(v.version_id, 5) + 1)),
       'REJECTED',
       'Check the spelling of names against the audio',
       (SELECT error_type_id FROM error_types WHERE code = 'SPELLING'),
       v.created_at + INTERVAL '1' HOUR
FROM   transcript_versions v
WHERE  MOD(v.version_id, 8) IN (6, 7);

-- 10. Version 2 for half of the rejected versions, approved by two reviewers
INSERT INTO transcript_versions (transcript_id, version_no, corrected_text, edited_by,
                                 error_type_id, change_note, created_at)
SELECT v.transcript_id, 2, v.corrected_text, v.edited_by,
       (SELECT error_type_id FROM error_types WHERE code = 'SPELLING'),
       'Names checked against the audio',
       v.created_at + INTERVAL '1' DAY
FROM   transcript_versions v
WHERE  v.version_no = 1 AND MOD(v.version_id, 8) = 6;

INSERT INTO reviews (version_id, reviewer_id, decision, reviewed_at)
SELECT v.version_id,
       (SELECT user_id FROM users WHERE username = 'rev0' || (MOD(v.version_id + n.k, 5) + 1)),
       'APPROVED',
       v.created_at + NUMTODSINTERVAL(n.k + 1, 'HOUR')
FROM   transcript_versions v
CROSS JOIN (SELECT LEVEL - 1 AS k FROM dual CONNECT BY LEVEL <= 2) n
WHERE  v.version_no = 2;

-- 11. FLAGS on clips without corrections: open, returned or archived
INSERT INTO flags (clip_id, flagged_by, error_type_id, reason, status, resolution,
                   resolved_by, created_at, resolved_at)
SELECT c.clip_id,
       (SELECT user_id FROM users WHERE username = 'contrib0' || (MOD(c.clip_id, 7) + 1)),
       (SELECT error_type_id FROM error_types
        WHERE  code = CASE WHEN MOD(c.clip_id, 3) = 0 THEN 'NOISE' ELSE 'MISMATCH' END),
       CASE WHEN MOD(c.clip_id, 3) = 0 THEN 'Background noise covers some words'
            ELSE 'Audio and text do not match' END,
       CASE WHEN MOD(TRUNC(c.clip_id / 100), 3) = 0 THEN 'OPEN' ELSE 'RESOLVED' END,
       CASE MOD(TRUNC(c.clip_id / 100), 3) WHEN 1 THEN 'RETURNED' WHEN 2 THEN 'ARCHIVED' END,
       CASE WHEN MOD(TRUNC(c.clip_id / 100), 3) > 0
            THEN (SELECT user_id FROM users WHERE username = 'admin01') END,
       TIMESTAMP '2026-12-02 09:00:00' + NUMTODSINTERVAL(c.clip_id, 'MINUTE'),
       CASE WHEN MOD(TRUNC(c.clip_id / 100), 3) > 0
            THEN TIMESTAMP '2026-12-03 09:00:00' + NUMTODSINTERVAL(c.clip_id, 'MINUTE') END
FROM   clips c
WHERE  MOD(c.clip_id, 100) = 7
AND    NOT EXISTS (SELECT 1 FROM transcripts t JOIN transcript_versions v
                   ON v.transcript_id = t.transcript_id WHERE t.clip_id = c.clip_id);

-- 12. Clip status from the workflow (latest version and flags)
UPDATE clips c SET status = 'APPROVED'
WHERE  EXISTS (SELECT 1
               FROM   transcripts t
               JOIN   transcript_versions v ON v.transcript_id = t.transcript_id
               WHERE  t.clip_id = c.clip_id
               AND    v.version_no = (SELECT MAX(version_no) FROM transcript_versions
                                      WHERE transcript_id = t.transcript_id)
               AND   (SELECT COUNT(*) FROM reviews r
                      WHERE r.version_id = v.version_id AND r.decision = 'APPROVED') >= 2);

UPDATE clips c SET status = 'IN_REVIEW'
WHERE  status = 'PENDING'
AND    EXISTS (SELECT 1 FROM transcripts t JOIN transcript_versions v
               ON v.transcript_id = t.transcript_id
               JOIN reviews r ON r.version_id = v.version_id
               WHERE t.clip_id = c.clip_id AND r.decision = 'APPROVED');

UPDATE clips c SET status = 'NEEDS_REWORK',
                   assigned_to = (SELECT v.edited_by FROM transcripts t
                                  JOIN transcript_versions v ON v.transcript_id = t.transcript_id
                                  WHERE t.clip_id = c.clip_id AND v.version_no = 1)
WHERE  status = 'PENDING'
AND    EXISTS (SELECT 1 FROM transcripts t JOIN transcript_versions v
               ON v.transcript_id = t.transcript_id
               JOIN reviews r ON r.version_id = v.version_id
               WHERE t.clip_id = c.clip_id AND r.decision = 'REJECTED');

UPDATE clips c SET status = 'FLAGGED'
WHERE  EXISTS (SELECT 1 FROM flags f WHERE f.clip_id = c.clip_id AND f.status = 'OPEN');

UPDATE clips c SET status = 'ARCHIVED'
WHERE  EXISTS (SELECT 1 FROM flags f WHERE f.clip_id = c.clip_id AND f.resolution = 'ARCHIVED');

-- 13. Pending clips handed to a contributor
UPDATE clips SET assigned_to = (SELECT user_id FROM users WHERE username = 'contrib08')
WHERE  status = 'PENDING' AND MOD(clip_id, 50) = 1;

COMMIT;

-- Optimizer statistics for the new data
EXEC DBMS_STATS.GATHER_SCHEMA_STATS(USER)

-- Confirm
COLUMN table_name FORMAT A22
SELECT 'DATASET_SOURCES' AS table_name, COUNT(*) AS row_count FROM dataset_sources
UNION ALL SELECT 'SPEAKERS',            COUNT(*) FROM speakers
UNION ALL SELECT 'RECORDING_SESSIONS',  COUNT(*) FROM recording_sessions
UNION ALL SELECT 'CLIPS',               COUNT(*) FROM clips
UNION ALL SELECT 'TRANSCRIPTS',         COUNT(*) FROM transcripts
UNION ALL SELECT 'ERROR_TYPES',         COUNT(*) FROM error_types
UNION ALL SELECT 'USERS',               COUNT(*) FROM users
UNION ALL SELECT 'TRANSCRIPT_VERSIONS', COUNT(*) FROM transcript_versions
UNION ALL SELECT 'REVIEWS',             COUNT(*) FROM reviews
UNION ALL SELECT 'FLAGS',               COUNT(*) FROM flags
UNION ALL SELECT 'AUDIT_LOG',           COUNT(*) FROM audit_log;

SELECT status, COUNT(*) AS clips
FROM   clips
GROUP  BY status
ORDER  BY status;

SHOW CON_NAME
SHOW USER
