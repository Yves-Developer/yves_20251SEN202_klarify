/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 10_validation.sql - row counts, orphan checks and constraint status
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- 1. Row counts: staging against the tables
COLUMN check_name FORMAT A40
SELECT 'Raw lines in staging'            AS check_name, COUNT(*) AS row_count FROM stg_tts_raw
UNION ALL SELECT 'Rows after cleaning',                COUNT(*) FROM stg_tts_clean
UNION ALL SELECT 'CLIPS',                              COUNT(*) FROM clips
UNION ALL SELECT 'TRANSCRIPTS',                        COUNT(*) FROM transcripts
UNION ALL SELECT 'Distinct sessions in staging',       COUNT(DISTINCT session_no) FROM stg_tts_clean
UNION ALL SELECT 'RECORDING_SESSIONS',                 COUNT(*) FROM recording_sessions;

-- Staging rows that did not reach the tables (expect 0)
SELECT COUNT(*) AS missing_in_clips
FROM   stg_tts_clean s
WHERE  NOT EXISTS (SELECT 1 FROM clips c WHERE c.clip_code = s.clip_code);

-- Text changed during the move (expect 0)
SELECT COUNT(*) AS text_differences
FROM   stg_tts_clean s
JOIN   clips c       ON c.clip_code = s.clip_code
JOIN   transcripts t ON t.clip_id   = c.clip_id
WHERE  t.original_text <> s.original_text;

-- 2. Orphan checks: child rows without a parent (expect 0 in every row)
COLUMN foreign_key FORMAT A40
SELECT 'fk_recording_sessions_dataset_sources' AS foreign_key, COUNT(*) AS orphans
FROM   recording_sessions c WHERE NOT EXISTS (SELECT 1 FROM dataset_sources p WHERE p.source_id = c.source_id)
UNION ALL
SELECT 'fk_recording_sessions_speakers', COUNT(*)
FROM   recording_sessions c WHERE NOT EXISTS (SELECT 1 FROM speakers p WHERE p.speaker_id = c.speaker_id)
UNION ALL
SELECT 'fk_clips_recording_sessions', COUNT(*)
FROM   clips c WHERE NOT EXISTS (SELECT 1 FROM recording_sessions p WHERE p.session_id = c.session_id)
UNION ALL
SELECT 'fk_clips_users', COUNT(*)
FROM   clips c WHERE c.assigned_to IS NOT NULL
AND    NOT EXISTS (SELECT 1 FROM users p WHERE p.user_id = c.assigned_to)
UNION ALL
SELECT 'fk_transcripts_clips', COUNT(*)
FROM   transcripts c WHERE NOT EXISTS (SELECT 1 FROM clips p WHERE p.clip_id = c.clip_id)
UNION ALL
SELECT 'fk_transcript_versions_transcripts', COUNT(*)
FROM   transcript_versions c WHERE NOT EXISTS (SELECT 1 FROM transcripts p WHERE p.transcript_id = c.transcript_id)
UNION ALL
SELECT 'fk_transcript_versions_users', COUNT(*)
FROM   transcript_versions c WHERE NOT EXISTS (SELECT 1 FROM users p WHERE p.user_id = c.edited_by)
UNION ALL
SELECT 'fk_transcript_versions_error_types', COUNT(*)
FROM   transcript_versions c WHERE c.error_type_id IS NOT NULL
AND    NOT EXISTS (SELECT 1 FROM error_types p WHERE p.error_type_id = c.error_type_id)
UNION ALL
SELECT 'fk_reviews_transcript_versions', COUNT(*)
FROM   reviews c WHERE NOT EXISTS (SELECT 1 FROM transcript_versions p WHERE p.version_id = c.version_id)
UNION ALL
SELECT 'fk_reviews_users', COUNT(*)
FROM   reviews c WHERE NOT EXISTS (SELECT 1 FROM users p WHERE p.user_id = c.reviewer_id)
UNION ALL
SELECT 'fk_reviews_error_types', COUNT(*)
FROM   reviews c WHERE c.error_type_id IS NOT NULL
AND    NOT EXISTS (SELECT 1 FROM error_types p WHERE p.error_type_id = c.error_type_id)
UNION ALL
SELECT 'fk_flags_clips', COUNT(*)
FROM   flags c WHERE NOT EXISTS (SELECT 1 FROM clips p WHERE p.clip_id = c.clip_id)
UNION ALL
SELECT 'fk_flags_users_flagged', COUNT(*)
FROM   flags c WHERE NOT EXISTS (SELECT 1 FROM users p WHERE p.user_id = c.flagged_by)
UNION ALL
SELECT 'fk_flags_users_resolved', COUNT(*)
FROM   flags c WHERE c.resolved_by IS NOT NULL
AND    NOT EXISTS (SELECT 1 FROM users p WHERE p.user_id = c.resolved_by)
UNION ALL
SELECT 'fk_flags_error_types', COUNT(*)
FROM   flags c WHERE NOT EXISTS (SELECT 1 FROM error_types p WHERE p.error_type_id = c.error_type_id)
UNION ALL
SELECT 'fk_audit_log_users', COUNT(*)
FROM   audit_log c WHERE c.user_id IS NOT NULL
AND    NOT EXISTS (SELECT 1 FROM users p WHERE p.user_id = c.user_id);

-- 3. Constraint status after the load (expect only ENABLED / VALIDATED)
COLUMN status    FORMAT A8
COLUMN validated FORMAT A13
SELECT constraint_type AS type, status, validated, COUNT(*) AS total
FROM   user_constraints
WHERE  constraint_type IN ('P', 'R', 'U', 'C')
GROUP  BY constraint_type, status, validated
ORDER  BY constraint_type;

-- The read-only view constraint (type O) is never validated: it protects a view, not table rows
COLUMN constraint_name FORMAT A22
COLUMN table_name      FORMAT A22
SELECT constraint_name, table_name, constraint_type AS type, status, validated
FROM   user_constraints
WHERE  constraint_type = 'O';

SHOW CON_NAME
SHOW USER
