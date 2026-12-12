/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 04_simple_triggers.sql - weekday and holiday rule on the business tables
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- One statement-level trigger per table: it runs once per statement, checks the rule
-- and logs the attempt. CLIPS uses the compound trigger in script 05 instead.

CREATE OR REPLACE TRIGGER trg_dataset_sources_dml_rule
BEFORE INSERT OR UPDATE OR DELETE ON dataset_sources
BEGIN
  pkg_dml_audit.check_rule('DATASET_SOURCES',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_speakers_dml_rule
BEFORE INSERT OR UPDATE OR DELETE ON speakers
BEGIN
  pkg_dml_audit.check_rule('SPEAKERS',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_recording_sessions_dml_rule
BEFORE INSERT OR UPDATE OR DELETE ON recording_sessions
BEGIN
  pkg_dml_audit.check_rule('RECORDING_SESSIONS',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_transcripts_dml_rule
BEFORE INSERT OR UPDATE OR DELETE ON transcripts
BEGIN
  pkg_dml_audit.check_rule('TRANSCRIPTS',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_error_types_dml_rule
BEFORE INSERT OR UPDATE OR DELETE ON error_types
BEGIN
  pkg_dml_audit.check_rule('ERROR_TYPES',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_users_dml_rule
BEFORE INSERT OR UPDATE OR DELETE ON users
BEGIN
  pkg_dml_audit.check_rule('USERS',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_transcript_versions_dml_rule
BEFORE INSERT OR UPDATE OR DELETE ON transcript_versions
BEGIN
  pkg_dml_audit.check_rule('TRANSCRIPT_VERSIONS',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_reviews_dml_rule
BEFORE INSERT OR UPDATE OR DELETE ON reviews
BEGIN
  pkg_dml_audit.check_rule('REVIEWS',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_flags_dml_rule
BEFORE INSERT OR UPDATE OR DELETE ON flags
BEGIN
  pkg_dml_audit.check_rule('FLAGS',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

CREATE OR REPLACE TRIGGER trg_holidays_dml_rule
BEFORE INSERT OR UPDATE OR DELETE ON holidays
BEGIN
  pkg_dml_audit.check_rule('HOLIDAYS',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END;
/

COLUMN trigger_name FORMAT A34
COLUMN table_name   FORMAT A20
COLUMN trigger_type FORMAT A16
SELECT trigger_name, table_name, trigger_type, status
FROM   user_triggers
ORDER  BY table_name;

SHOW CON_NAME
