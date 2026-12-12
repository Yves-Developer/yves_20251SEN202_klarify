/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 02_constraints.sql - foreign key, unique and check constraints
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- DATASET_SOURCES
ALTER TABLE dataset_sources ADD (
  CONSTRAINT uq_dataset_sources_source_name UNIQUE (source_name) USING INDEX TABLESPACE klarify_idx,
  CONSTRAINT uq_dataset_sources_source_url  UNIQUE (source_url)  USING INDEX TABLESPACE klarify_idx,
  CONSTRAINT ck_dataset_sources_source_url    CHECK (source_url LIKE 'https://%'),
  CONSTRAINT ck_dataset_sources_language_code CHECK (REGEXP_LIKE(language_code, '^[a-z]{2,3}$')),
  CONSTRAINT ck_dataset_sources_collected_on  CHECK (source_updated_on IS NULL OR collected_on >= source_updated_on)
);

-- SPEAKERS
ALTER TABLE speakers ADD (
  CONSTRAINT uq_speakers_speaker_code UNIQUE (speaker_code) USING INDEX TABLESPACE klarify_idx,
  CONSTRAINT ck_speakers_speaker_code CHECK (REGEXP_LIKE(speaker_code, '^SPK-[0-9]{2}$')),
  CONSTRAINT ck_speakers_gender       CHECK (gender IN ('FEMALE', 'MALE'))
);

-- RECORDING_SESSIONS
ALTER TABLE recording_sessions ADD (
  CONSTRAINT fk_recording_sessions_dataset_sources FOREIGN KEY (source_id)
    REFERENCES dataset_sources (source_id),
  CONSTRAINT fk_recording_sessions_speakers FOREIGN KEY (speaker_id)
    REFERENCES speakers (speaker_id),
  CONSTRAINT uq_recording_sessions_session_no UNIQUE (source_id, session_no) USING INDEX TABLESPACE klarify_idx,
  CONSTRAINT ck_recording_sessions_session_no CHECK (session_no > 0)
);

-- USERS
ALTER TABLE users ADD (
  CONSTRAINT uq_users_username UNIQUE (username) USING INDEX TABLESPACE klarify_idx,
  CONSTRAINT uq_users_email    UNIQUE (email)    USING INDEX TABLESPACE klarify_idx,
  CONSTRAINT ck_users_username  CHECK (REGEXP_LIKE(username, '^[a-z0-9_.]{3,30}$')),
  CONSTRAINT ck_users_email     CHECK (REGEXP_LIKE(email, '^[^@ ]+@[^@ ]+\.[A-Za-z]{2,}$')),
  CONSTRAINT ck_users_role      CHECK (role IN ('CONTRIBUTOR', 'REVIEWER', 'ADMIN')),
  CONSTRAINT ck_users_is_active CHECK (is_active IN ('Y', 'N'))
);

-- CLIPS
ALTER TABLE clips ADD (
  CONSTRAINT fk_clips_recording_sessions FOREIGN KEY (session_id)
    REFERENCES recording_sessions (session_id),
  CONSTRAINT fk_clips_users FOREIGN KEY (assigned_to)
    REFERENCES users (user_id) ON DELETE SET NULL,
  CONSTRAINT uq_clips_clip_code   UNIQUE (clip_code)               USING INDEX TABLESPACE klarify_idx,
  CONSTRAINT uq_clips_file_name   UNIQUE (file_name)               USING INDEX TABLESPACE klarify_idx,
  CONSTRAINT uq_clips_sentence_no UNIQUE (session_id, sentence_no) USING INDEX TABLESPACE klarify_idx,
  CONSTRAINT ck_clips_sentence_no CHECK (sentence_no > 0),
  CONSTRAINT ck_clips_clip_code   CHECK (REGEXP_LIKE(clip_code, '^TTS_[0-9]+_[0-9]+$')),
  CONSTRAINT ck_clips_file_name   CHECK (REGEXP_LIKE(file_name, '^TTS [0-9]+_[0-9]+\.wav$')),
  CONSTRAINT ck_clips_status      CHECK (status IN ('PENDING', 'FLAGGED', 'IN_REVIEW',
                                                    'NEEDS_REWORK', 'APPROVED', 'ARCHIVED'))
);

-- TRANSCRIPTS
ALTER TABLE transcripts ADD (
  CONSTRAINT fk_transcripts_clips FOREIGN KEY (clip_id)
    REFERENCES clips (clip_id) ON DELETE CASCADE,
  CONSTRAINT uq_transcripts_clip_id UNIQUE (clip_id) USING INDEX TABLESPACE klarify_idx,
  CONSTRAINT ck_transcripts_original_text CHECK (TRIM(original_text) IS NOT NULL
                                                 AND original_text NOT LIKE '"%'
                                                 AND original_text NOT LIKE '%"')
);

-- ERROR_TYPES
ALTER TABLE error_types ADD (
  CONSTRAINT uq_error_types_code UNIQUE (code) USING INDEX TABLESPACE klarify_idx,
  CONSTRAINT uq_error_types_name UNIQUE (name) USING INDEX TABLESPACE klarify_idx,
  CONSTRAINT ck_error_types_code CHECK (code = UPPER(code))
);

-- TRANSCRIPT_VERSIONS
ALTER TABLE transcript_versions ADD (
  CONSTRAINT fk_transcript_versions_transcripts FOREIGN KEY (transcript_id)
    REFERENCES transcripts (transcript_id) ON DELETE CASCADE,
  CONSTRAINT fk_transcript_versions_users FOREIGN KEY (edited_by)
    REFERENCES users (user_id),
  CONSTRAINT fk_transcript_versions_error_types FOREIGN KEY (error_type_id)
    REFERENCES error_types (error_type_id) ON DELETE SET NULL,
  CONSTRAINT uq_transcript_versions_version_no UNIQUE (transcript_id, version_no) USING INDEX TABLESPACE klarify_idx,
  CONSTRAINT ck_transcript_versions_version_no     CHECK (version_no > 0),
  CONSTRAINT ck_transcript_versions_corrected_text CHECK (TRIM(corrected_text) IS NOT NULL)
);

-- REVIEWS
ALTER TABLE reviews ADD (
  CONSTRAINT fk_reviews_transcript_versions FOREIGN KEY (version_id)
    REFERENCES transcript_versions (version_id) ON DELETE CASCADE,
  CONSTRAINT fk_reviews_users FOREIGN KEY (reviewer_id)
    REFERENCES users (user_id),
  CONSTRAINT fk_reviews_error_types FOREIGN KEY (error_type_id)
    REFERENCES error_types (error_type_id) ON DELETE SET NULL,
  CONSTRAINT uq_reviews_reviewer_id UNIQUE (version_id, reviewer_id) USING INDEX TABLESPACE klarify_idx,
  CONSTRAINT ck_reviews_decision     CHECK (decision IN ('APPROVED', 'REJECTED')),
  CONSTRAINT ck_reviews_comment_text CHECK (decision = 'APPROVED' OR comment_text IS NOT NULL)
);

-- FLAGS
ALTER TABLE flags ADD (
  CONSTRAINT fk_flags_clips FOREIGN KEY (clip_id)
    REFERENCES clips (clip_id),
  CONSTRAINT fk_flags_users_flagged FOREIGN KEY (flagged_by)
    REFERENCES users (user_id),
  CONSTRAINT fk_flags_users_resolved FOREIGN KEY (resolved_by)
    REFERENCES users (user_id),
  CONSTRAINT fk_flags_error_types FOREIGN KEY (error_type_id)
    REFERENCES error_types (error_type_id),
  CONSTRAINT ck_flags_status      CHECK (status IN ('OPEN', 'RESOLVED')),
  CONSTRAINT ck_flags_resolution  CHECK (resolution IN ('RETURNED', 'ARCHIVED')),
  CONSTRAINT ck_flags_resolved_by CHECK (
    (status = 'OPEN' AND resolution IS NULL AND resolved_by IS NULL AND resolved_at IS NULL)
    OR (status = 'RESOLVED' AND resolution IS NOT NULL AND resolved_by IS NOT NULL AND resolved_at IS NOT NULL)),
  CONSTRAINT ck_flags_resolved_at CHECK (resolved_at IS NULL OR resolved_at >= created_at)
);

-- AUDIT_LOG
ALTER TABLE audit_log ADD (
  CONSTRAINT fk_audit_log_users FOREIGN KEY (user_id)
    REFERENCES users (user_id) ON DELETE SET NULL,
  CONSTRAINT ck_audit_log_table_name CHECK (table_name = UPPER(table_name)),
  CONSTRAINT ck_audit_log_action     CHECK (action IN ('INSERT', 'UPDATE', 'DELETE', 'DENIED'))
);

-- Confirm
COLUMN constraint_name FORMAT A40
COLUMN table_name      FORMAT A20
COLUMN type            FORMAT A4
SELECT table_name, constraint_type AS type, COUNT(*) AS total
FROM   user_constraints
WHERE  table_name NOT LIKE 'BIN$%'
GROUP  BY table_name, constraint_type
ORDER  BY table_name, constraint_type;

SHOW CON_NAME
SHOW USER
