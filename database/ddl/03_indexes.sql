/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 03_indexes.sql - indexes on foreign keys and searched columns
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Foreign key columns (FK columns that lead a unique key already have an index)
CREATE INDEX idx_recording_sessions_speaker_id    ON recording_sessions (speaker_id)     TABLESPACE klarify_idx;
CREATE INDEX idx_clips_assigned_to                ON clips (assigned_to)                 TABLESPACE klarify_idx;
CREATE INDEX idx_transcript_versions_edited_by    ON transcript_versions (edited_by)     TABLESPACE klarify_idx;
CREATE INDEX idx_transcript_versions_error_type_id ON transcript_versions (error_type_id) TABLESPACE klarify_idx;
CREATE INDEX idx_reviews_reviewer_id              ON reviews (reviewer_id)               TABLESPACE klarify_idx;
CREATE INDEX idx_reviews_error_type_id            ON reviews (error_type_id)             TABLESPACE klarify_idx;
CREATE INDEX idx_flags_clip_id                    ON flags (clip_id)                     TABLESPACE klarify_idx;
CREATE INDEX idx_flags_flagged_by                 ON flags (flagged_by)                  TABLESPACE klarify_idx;
CREATE INDEX idx_flags_error_type_id              ON flags (error_type_id)               TABLESPACE klarify_idx;
CREATE INDEX idx_flags_resolved_by                ON flags (resolved_by)                 TABLESPACE klarify_idx;
CREATE INDEX idx_audit_log_user_id                ON audit_log (user_id)                 TABLESPACE klarify_idx;

-- Composite index: work queue (clips by status within a session)
CREATE INDEX idx_clips_status_session_id ON clips (status, session_id) TABLESPACE klarify_idx;

-- Composite index: history of one record in the audit log
CREATE INDEX idx_audit_log_table_name_record_id ON audit_log (table_name, record_id) TABLESPACE klarify_idx;

-- Function-based unique index: e-mail unique regardless of letter case
CREATE UNIQUE INDEX idx_users_lower_email ON users (LOWER(email)) TABLESPACE klarify_idx;

-- Confirm
COLUMN index_name      FORMAT A40
COLUMN table_name      FORMAT A20
COLUMN uniqueness      FORMAT A10
COLUMN tablespace_name FORMAT A14
SELECT index_name, table_name, uniqueness, tablespace_name
FROM   user_indexes
ORDER  BY table_name, index_name;

SHOW CON_NAME
SHOW USER
