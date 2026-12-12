/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 05_test_assign_pending_clips.sql - tests for prc_assign_pending_clips (bulk)
*/

SET ECHO OFF
SET FEEDBACK OFF
SET SERVEROUTPUT ON
SET LINESIZE 220
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- P10-01: Assign a batch of 10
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
  v_expected := 'assigned=10 rows_changed=10';
  SELECT COUNT(*) INTO v_before FROM clips WHERE assigned_to = tst_user_id('contrib01');
  v_n := 10;
  prc_assign_pending_clips(tst_user_id('contrib01'), v_n);
  SELECT COUNT(*) INTO v_after FROM clips WHERE assigned_to = tst_user_id('contrib01');
  v_actual := 'assigned=' || v_n || ' rows_changed=' || (v_after - v_before);
  tst_record('P10-01', 'prc_assign_pending_clips', 'NORMAL', 'Assign a batch of 10', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P10-01', 'prc_assign_pending_clips', 'NORMAL', 'Assign a batch of 10', v_expected, SQLERRM);
END;
/

-- P10-02: Batch of 250: three bulk fetches (limit 100)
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
  v_expected := 'assigned=250';
  v_n := 250;
  prc_assign_pending_clips(tst_user_id('contrib01'), v_n);
  v_actual := 'assigned=' || v_n;
  tst_record('P10-02', 'prc_assign_pending_clips', 'EDGE', 'Batch of 250: three bulk fetches (limit 100)', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P10-02', 'prc_assign_pending_clips', 'EDGE', 'Batch of 250: three bulk fetches (limit 100)', v_expected, SQLERRM);
END;
/

-- P10-03: Batch size NULL uses the default (50)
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
  v_expected := 'assigned=50';
  v_n := NULL;
  prc_assign_pending_clips(tst_user_id('contrib01'), v_n);
  v_actual := 'assigned=' || v_n;
  tst_record('P10-03', 'prc_assign_pending_clips', 'EDGE', 'Batch size NULL uses the default (50)', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P10-03', 'prc_assign_pending_clips', 'EDGE', 'Batch size NULL uses the default (50)', v_expected, SQLERRM);
END;
/

-- P10-04: Batch size 0 assigns nothing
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
  v_expected := 'assigned=0';
  v_n := 0;
  prc_assign_pending_clips(tst_user_id('contrib01'), v_n);
  v_actual := 'assigned=' || v_n;
  tst_record('P10-04', 'prc_assign_pending_clips', 'EDGE', 'Batch size 0 assigns nothing', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P10-04', 'prc_assign_pending_clips', 'EDGE', 'Batch size 0 assigns nothing', v_expected, SQLERRM);
END;
/

-- P10-05: Request more clips than are available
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
  v_expected := 'assigned=' || v_before;
  SELECT COUNT(*) INTO v_before FROM clips WHERE status = 'PENDING' AND assigned_to IS NULL;
  v_expected := 'assigned=' || v_before;
  v_n := 99999;
  prc_assign_pending_clips(tst_user_id('contrib01'), v_n);
  v_actual := 'assigned=' || v_n;
  tst_record('P10-05', 'prc_assign_pending_clips', 'EDGE', 'Request more clips than are available', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P10-05', 'prc_assign_pending_clips', 'EDGE', 'Request more clips than are available', v_expected, SQLERRM);
END;
/

-- P10-06: Negative batch size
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
  v_n := -5;
  prc_assign_pending_clips(tst_user_id('contrib01'), v_n);
  v_actual := 'assigned=' || v_n;
  tst_record('P10-06', 'prc_assign_pending_clips', 'INVALID', 'Negative batch size', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P10-06', 'prc_assign_pending_clips', 'INVALID', 'Negative batch size', v_expected, SQLERRM);
END;
/

-- P10-07: A REVIEWER cannot receive clips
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
  v_n := 10;
  prc_assign_pending_clips(tst_user_id('rev01'), v_n);
  v_actual := 'assigned=' || v_n;
  tst_record('P10-07', 'prc_assign_pending_clips', 'INVALID', 'A REVIEWER cannot receive clips', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P10-07', 'prc_assign_pending_clips', 'INVALID', 'A REVIEWER cannot receive clips', v_expected, SQLERRM);
END;
/

-- P10-08: User that does not exist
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
  v_n := 10;
  prc_assign_pending_clips(999999, v_n);
  v_actual := 'assigned=' || v_n;
  tst_record('P10-08', 'prc_assign_pending_clips', 'INVALID', 'User that does not exist', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P10-08', 'prc_assign_pending_clips', 'INVALID', 'User that does not exist', v_expected, SQLERRM);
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
WHERE  test_id LIKE 'P10%'
ORDER  BY test_id;

SHOW CON_NAME
