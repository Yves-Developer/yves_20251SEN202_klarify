/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 04_views.sql - reporting, summary and read-only views
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Reporting view: one readable row per clip, with its current text
CREATE OR REPLACE VIEW vw_clip_details AS
SELECT c.clip_id,
       c.clip_code,
       c.file_name,
       s.session_no,
       c.sentence_no,
       sp.speaker_code,
       c.status,
       u.username                                   AS assigned_to,
       t.original_text,
       NVL(v.corrected_text, t.original_text)       AS current_text,
       NVL(v.version_no, 0)                         AS version_count
FROM   clips c
JOIN   recording_sessions s  ON s.session_id  = c.session_id
JOIN   speakers sp           ON sp.speaker_id = s.speaker_id
JOIN   transcripts t         ON t.clip_id     = c.clip_id
LEFT JOIN users u            ON u.user_id     = c.assigned_to
LEFT JOIN (SELECT transcript_id, version_no, corrected_text
           FROM  (SELECT tv.transcript_id, tv.version_no, tv.corrected_text,
                         ROW_NUMBER() OVER (PARTITION BY tv.transcript_id
                                            ORDER BY tv.version_no DESC) AS rn
                  FROM   transcript_versions tv)
           WHERE  rn = 1) v
       ON v.transcript_id = t.transcript_id;

-- Summary view: review progress per recording session
CREATE OR REPLACE VIEW vw_session_progress AS
SELECT s.session_no,
       COUNT(*)                                                AS total_clips,
       SUM(CASE WHEN c.status = 'PENDING'      THEN 1 ELSE 0 END) AS pending,
       SUM(CASE WHEN c.status = 'IN_REVIEW'    THEN 1 ELSE 0 END) AS in_review,
       SUM(CASE WHEN c.status = 'NEEDS_REWORK' THEN 1 ELSE 0 END) AS needs_rework,
       SUM(CASE WHEN c.status = 'FLAGGED'      THEN 1 ELSE 0 END) AS flagged,
       SUM(CASE WHEN c.status = 'APPROVED'     THEN 1 ELSE 0 END) AS approved,
       SUM(CASE WHEN c.status = 'ARCHIVED'     THEN 1 ELSE 0 END) AS archived,
       ROUND(100 * SUM(CASE WHEN c.status = 'APPROVED' THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_approved
FROM   recording_sessions s
JOIN   clips c ON c.session_id = s.session_id
GROUP  BY s.session_no;

-- Protected view: the verified dataset for TTS export (read only)
CREATE OR REPLACE VIEW vw_approved_dataset AS
SELECT clip_code,
       file_name,
       speaker_code,
       current_text AS verified_text
FROM   vw_clip_details
WHERE  status = 'APPROVED'
WITH READ ONLY CONSTRAINT ro_approved_dataset;

-- Confirm
COLUMN view_name FORMAT A22
COLUMN read_only FORMAT A9
SELECT view_name, read_only
FROM   user_views
ORDER  BY view_name;

SHOW CON_NAME
SHOW USER
