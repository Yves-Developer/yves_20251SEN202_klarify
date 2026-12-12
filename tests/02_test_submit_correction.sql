/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 02_test_submit_correction.sql - tests for prc_submit_correction
*/

SET ECHO OFF
SET FEEDBACK OFF
SET SERVEROUTPUT ON
SET LINESIZE 220
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- P07-01: Correct a pending clip
DECLARE
  v_actual   VARCHAR2(400);
  v_expected VARCHAR2(200);
  v_clip     clips.clip_id%TYPE;
  v_version  transcript_versions.version_id%TYPE;
  v_ver_no   transcript_versions.version_no%TYPE;
  v_user     users.user_id%TYPE;
  v_status   clips.status%TYPE;
  v_text     transcript_versions.corrected_text%TYPE;
  v_flag     flags.flag_id%TYPE;
  v_n        PLS_INTEGER;
  v_before   PLS_INTEGER;
  v_after    PLS_INTEGER;
BEGIN
  v_expected := 'version=1 status=IN_REVIEW';
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'PENDING' AND assigned_to IS NULL;
  SELECT original_text INTO v_text FROM transcripts WHERE clip_id = v_clip;
  prc_submit_correction(v_clip, tst_user_id('contrib01'), v_text, 'PUNCTUATION', v_ver_no);
  SELECT status INTO v_status FROM clips WHERE clip_id = v_clip;
  v_actual := 'version=' || v_ver_no || ' status=' || v_status;
  tst_record('P07-01', 'prc_submit_correction', 'NORMAL', 'Correct a pending clip', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P07-01', 'prc_submit_correction', 'NORMAL', 'Correct a pending clip', v_expected, SQLERRM);
END;
/

-- P07-02: Resubmit a NEEDS_REWORK clip: version 2
DECLARE
  v_actual   VARCHAR2(400);
  v_expected VARCHAR2(200);
  v_clip     clips.clip_id%TYPE;
  v_version  transcript_versions.version_id%TYPE;
  v_ver_no   transcript_versions.version_no%TYPE;
  v_user     users.user_id%TYPE;
  v_status   clips.status%TYPE;
  v_text     transcript_versions.corrected_text%TYPE;
  v_flag     flags.flag_id%TYPE;
  v_n        PLS_INTEGER;
  v_before   PLS_INTEGER;
  v_after    PLS_INTEGER;
BEGIN
  v_expected := 'version=2 status=IN_REVIEW';
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'NEEDS_REWORK';
  v_text := fn_current_text(v_clip) || ' cyane';
  prc_submit_correction(v_clip, tst_user_id('contrib02'), v_text, 'spelling', v_ver_no);
  SELECT status INTO v_status FROM clips WHERE clip_id = v_clip;
  v_actual := 'version=' || v_ver_no || ' status=' || v_status;
  tst_record('P07-02', 'prc_submit_correction', 'EDGE', 'Resubmit a NEEDS_REWORK clip: version 2', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P07-02', 'prc_submit_correction', 'EDGE', 'Resubmit a NEEDS_REWORK clip: version 2', v_expected, SQLERRM);
END;
/

-- P07-03: Correction equal to the current text
DECLARE
  v_actual   VARCHAR2(400);
  v_expected VARCHAR2(200);
  v_clip     clips.clip_id%TYPE;
  v_version  transcript_versions.version_id%TYPE;
  v_ver_no   transcript_versions.version_no%TYPE;
  v_user     users.user_id%TYPE;
  v_status   clips.status%TYPE;
  v_text     transcript_versions.corrected_text%TYPE;
  v_flag     flags.flag_id%TYPE;
  v_n        PLS_INTEGER;
  v_before   PLS_INTEGER;
  v_after    PLS_INTEGER;
BEGIN
  v_expected := 'ORA-20010';
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'IN_REVIEW';
  prc_submit_correction(v_clip, tst_user_id('contrib01'), fn_current_text(v_clip), NULL, v_ver_no);
  v_actual := 'version=' || v_ver_no;
  tst_record('P07-03', 'prc_submit_correction', 'EDGE', 'Correction equal to the current text', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P07-03', 'prc_submit_correction', 'EDGE', 'Correction equal to the current text', v_expected, SQLERRM);
END;
/

-- P07-04: Edit an APPROVED clip (rule 3)
DECLARE
  v_actual   VARCHAR2(400);
  v_expected VARCHAR2(200);
  v_clip     clips.clip_id%TYPE;
  v_version  transcript_versions.version_id%TYPE;
  v_ver_no   transcript_versions.version_no%TYPE;
  v_user     users.user_id%TYPE;
  v_status   clips.status%TYPE;
  v_text     transcript_versions.corrected_text%TYPE;
  v_flag     flags.flag_id%TYPE;
  v_n        PLS_INTEGER;
  v_before   PLS_INTEGER;
  v_after    PLS_INTEGER;
BEGIN
  v_expected := 'ORA-20002';
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'APPROVED';
  prc_submit_correction(v_clip, tst_user_id('contrib01'), 'Igisubizo gishya', NULL, v_ver_no);
  v_actual := 'version=' || v_ver_no;
  tst_record('P07-04', 'prc_submit_correction', 'INVALID', 'Edit an APPROVED clip (rule 3)', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P07-04', 'prc_submit_correction', 'INVALID', 'Edit an APPROVED clip (rule 3)', v_expected, SQLERRM);
END;
/

-- P07-05: Edit a FLAGGED clip
DECLARE
  v_actual   VARCHAR2(400);
  v_expected VARCHAR2(200);
  v_clip     clips.clip_id%TYPE;
  v_version  transcript_versions.version_id%TYPE;
  v_ver_no   transcript_versions.version_no%TYPE;
  v_user     users.user_id%TYPE;
  v_status   clips.status%TYPE;
  v_text     transcript_versions.corrected_text%TYPE;
  v_flag     flags.flag_id%TYPE;
  v_n        PLS_INTEGER;
  v_before   PLS_INTEGER;
  v_after    PLS_INTEGER;
BEGIN
  v_expected := 'ORA-20003';
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'FLAGGED';
  prc_submit_correction(v_clip, tst_user_id('contrib01'), 'Igisubizo gishya', NULL, v_ver_no);
  v_actual := 'version=' || v_ver_no;
  tst_record('P07-05', 'prc_submit_correction', 'INVALID', 'Edit a FLAGGED clip', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P07-05', 'prc_submit_correction', 'INVALID', 'Edit a FLAGGED clip', v_expected, SQLERRM);
END;
/

-- P07-06: A REVIEWER submits a correction
DECLARE
  v_actual   VARCHAR2(400);
  v_expected VARCHAR2(200);
  v_clip     clips.clip_id%TYPE;
  v_version  transcript_versions.version_id%TYPE;
  v_ver_no   transcript_versions.version_no%TYPE;
  v_user     users.user_id%TYPE;
  v_status   clips.status%TYPE;
  v_text     transcript_versions.corrected_text%TYPE;
  v_flag     flags.flag_id%TYPE;
  v_n        PLS_INTEGER;
  v_before   PLS_INTEGER;
  v_after    PLS_INTEGER;
BEGIN
  v_expected := 'ORA-20005';
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'PENDING' AND assigned_to IS NULL;
  prc_submit_correction(v_clip, tst_user_id('rev01'), 'Igisubizo gishya', NULL, v_ver_no);
  v_actual := 'version=' || v_ver_no;
  tst_record('P07-06', 'prc_submit_correction', 'INVALID', 'A REVIEWER submits a correction', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P07-06', 'prc_submit_correction', 'INVALID', 'A REVIEWER submits a correction', v_expected, SQLERRM);
END;
/

-- P07-07: Unknown error type TYPO
DECLARE
  v_actual   VARCHAR2(400);
  v_expected VARCHAR2(200);
  v_clip     clips.clip_id%TYPE;
  v_version  transcript_versions.version_id%TYPE;
  v_ver_no   transcript_versions.version_no%TYPE;
  v_user     users.user_id%TYPE;
  v_status   clips.status%TYPE;
  v_text     transcript_versions.corrected_text%TYPE;
  v_flag     flags.flag_id%TYPE;
  v_n        PLS_INTEGER;
  v_before   PLS_INTEGER;
  v_after    PLS_INTEGER;
BEGIN
  v_expected := 'ORA-20006';
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'PENDING' AND assigned_to IS NULL;
  prc_submit_correction(v_clip, tst_user_id('contrib01'), 'Igisubizo gishya', 'TYPO', v_ver_no);
  v_actual := 'version=' || v_ver_no;
  tst_record('P07-07', 'prc_submit_correction', 'INVALID', 'Unknown error type TYPO', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P07-07', 'prc_submit_correction', 'INVALID', 'Unknown error type TYPO', v_expected, SQLERRM);
END;
/

-- P07-08: Empty text
DECLARE
  v_actual   VARCHAR2(400);
  v_expected VARCHAR2(200);
  v_clip     clips.clip_id%TYPE;
  v_version  transcript_versions.version_id%TYPE;
  v_ver_no   transcript_versions.version_no%TYPE;
  v_user     users.user_id%TYPE;
  v_status   clips.status%TYPE;
  v_text     transcript_versions.corrected_text%TYPE;
  v_flag     flags.flag_id%TYPE;
  v_n        PLS_INTEGER;
  v_before   PLS_INTEGER;
  v_after    PLS_INTEGER;
BEGIN
  v_expected := 'ORA-20009';
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'PENDING' AND assigned_to IS NULL;
  prc_submit_correction(v_clip, tst_user_id('contrib01'), '  ', NULL, v_ver_no);
  v_actual := 'version=' || v_ver_no;
  tst_record('P07-08', 'prc_submit_correction', 'INVALID', 'Empty text', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P07-08', 'prc_submit_correction', 'INVALID', 'Empty text', v_expected, SQLERRM);
END;
/

-- P07-09: Clip that does not exist
DECLARE
  v_actual   VARCHAR2(400);
  v_expected VARCHAR2(200);
  v_clip     clips.clip_id%TYPE;
  v_version  transcript_versions.version_id%TYPE;
  v_ver_no   transcript_versions.version_no%TYPE;
  v_user     users.user_id%TYPE;
  v_status   clips.status%TYPE;
  v_text     transcript_versions.corrected_text%TYPE;
  v_flag     flags.flag_id%TYPE;
  v_n        PLS_INTEGER;
  v_before   PLS_INTEGER;
  v_after    PLS_INTEGER;
BEGIN
  v_expected := 'ORA-20012';
  prc_submit_correction(999999, tst_user_id('contrib01'), 'Igisubizo gishya', NULL, v_ver_no);
  v_actual := 'version=' || v_ver_no;
  tst_record('P07-09', 'prc_submit_correction', 'INVALID', 'Clip that does not exist', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P07-09', 'prc_submit_correction', 'INVALID', 'Clip that does not exist', v_expected, SQLERRM);
END;
/

-- P07-10: Inactive contributor
DECLARE
  v_actual   VARCHAR2(400);
  v_expected VARCHAR2(200);
  v_clip     clips.clip_id%TYPE;
  v_version  transcript_versions.version_id%TYPE;
  v_ver_no   transcript_versions.version_no%TYPE;
  v_user     users.user_id%TYPE;
  v_status   clips.status%TYPE;
  v_text     transcript_versions.corrected_text%TYPE;
  v_flag     flags.flag_id%TYPE;
  v_n        PLS_INTEGER;
  v_before   PLS_INTEGER;
  v_after    PLS_INTEGER;
BEGIN
  v_expected := 'ORA-20004';
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'PENDING' AND assigned_to IS NULL;
  UPDATE users SET is_active = 'N' WHERE username = 'contrib02';
  prc_submit_correction(v_clip, tst_user_id('contrib02'), 'Igisubizo gishya', NULL, v_ver_no);
  v_actual := 'version=' || v_ver_no;
  tst_record('P07-10', 'prc_submit_correction', 'INVALID', 'Inactive contributor', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P07-10', 'prc_submit_correction', 'INVALID', 'Inactive contributor', v_expected, SQLERRM);
END;
/

ROLLBACK;

-- Recorded results
COLUMN test_id     FORMAT A7
COLUMN test_type   FORMAT A7
COLUMN description FORMAT A42
COLUMN expected    FORMAT A30
COLUMN actual      FORMAT A62
COLUMN result      FORMAT A6
SELECT test_id, test_type, description, expected, SUBSTR(actual, 1, 62) AS actual, result
FROM   test_log
WHERE  test_id LIKE 'P07%'
ORDER  BY test_id;

SHOW CON_NAME
