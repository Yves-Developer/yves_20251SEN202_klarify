/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 04_test_flag_clip.sql - tests for prc_flag_clip
*/

SET ECHO OFF
SET FEEDBACK OFF
SET SERVEROUTPUT ON
SET LINESIZE 220
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- P09-01: Flag a pending clip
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
  v_expected := 'status=FLAGGED flag_created=Y';
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'PENDING' AND assigned_to IS NULL;
  prc_flag_clip(v_clip, tst_user_id('contrib03'), 'NOISE', 'Urusaku rwinshi', v_flag);
  SELECT status INTO v_status FROM clips WHERE clip_id = v_clip;
  v_actual := 'status=' || v_status || ' flag_created=' || CASE WHEN v_flag IS NOT NULL THEN 'Y' ELSE 'N' END;
  tst_record('P09-01', 'prc_flag_clip', 'NORMAL', 'Flag a pending clip', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P09-01', 'prc_flag_clip', 'NORMAL', 'Flag a pending clip', v_expected, SQLERRM);
END;
/

-- P09-02: Flag an IN_REVIEW clip; code ' noise '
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
  v_expected := 'status=FLAGGED';
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'IN_REVIEW';
  prc_flag_clip(v_clip, tst_user_id('rev02'), ' noise ', 'Audio is cut', v_flag);
  SELECT status INTO v_status FROM clips WHERE clip_id = v_clip;
  v_actual := 'status=' || v_status;
  tst_record('P09-02', 'prc_flag_clip', 'EDGE', 'Flag an IN_REVIEW clip; code '' noise ''', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P09-02', 'prc_flag_clip', 'EDGE', 'Flag an IN_REVIEW clip; code '' noise ''', v_expected, SQLERRM);
END;
/

-- P09-03: Clip is already FLAGGED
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
  prc_flag_clip(v_clip, tst_user_id('contrib03'), 'NOISE', 'Again', v_flag);
  v_actual := 'flag=' || v_flag;
  tst_record('P09-03', 'prc_flag_clip', 'INVALID', 'Clip is already FLAGGED', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P09-03', 'prc_flag_clip', 'INVALID', 'Clip is already FLAGGED', v_expected, SQLERRM);
END;
/

-- P09-04: Clip is APPROVED (final)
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
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'APPROVED';
  prc_flag_clip(v_clip, tst_user_id('contrib03'), 'NOISE', 'Noise', v_flag);
  v_actual := 'flag=' || v_flag;
  tst_record('P09-04', 'prc_flag_clip', 'INVALID', 'Clip is APPROVED (final)', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P09-04', 'prc_flag_clip', 'INVALID', 'Clip is APPROVED (final)', v_expected, SQLERRM);
END;
/

-- P09-05: Flag without a reason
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
  prc_flag_clip(v_clip, tst_user_id('contrib03'), 'NOISE', NULL, v_flag);
  v_actual := 'flag=' || v_flag;
  tst_record('P09-05', 'prc_flag_clip', 'INVALID', 'Flag without a reason', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P09-05', 'prc_flag_clip', 'INVALID', 'Flag without a reason', v_expected, SQLERRM);
END;
/

-- P09-06: Unknown error type HUM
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
  prc_flag_clip(v_clip, tst_user_id('contrib03'), 'HUM', 'Noise', v_flag);
  v_actual := 'flag=' || v_flag;
  tst_record('P09-06', 'prc_flag_clip', 'INVALID', 'Unknown error type HUM', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P09-06', 'prc_flag_clip', 'INVALID', 'Unknown error type HUM', v_expected, SQLERRM);
END;
/

-- P09-07: User that does not exist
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
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'PENDING' AND assigned_to IS NULL;
  prc_flag_clip(v_clip, 999999, 'NOISE', 'Noise', v_flag);
  v_actual := 'flag=' || v_flag;
  tst_record('P09-07', 'prc_flag_clip', 'INVALID', 'User that does not exist', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P09-07', 'prc_flag_clip', 'INVALID', 'User that does not exist', v_expected, SQLERRM);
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
WHERE  test_id LIKE 'P09%'
ORDER  BY test_id;

SHOW CON_NAME
