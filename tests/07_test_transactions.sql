/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 07_test_transactions.sql - COMMIT, ROLLBACK and SAVEPOINT tests
*/

SET ECHO OFF
SET FEEDBACK OFF
SET SERVEROUTPUT ON
SET LINESIZE 220
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- T07-01: Failure part-way: flag update undone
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
  v_expected := 'error=ORA-20003 flag=OPEN';
  SELECT MIN(flag_id) INTO v_flag FROM flags WHERE status = 'OPEN';
  SELECT clip_id INTO v_clip FROM flags WHERE flag_id = v_flag;
  -- Setup: the clip is no longer FLAGGED, so set_clip_status will fail AFTER the flag update
  UPDATE clips SET status = 'PENDING' WHERE clip_id = v_clip;
  BEGIN
    pkg_klarify.resolve_flag(v_flag, tst_user_id('admin01'), 'RETURNED', v_status);
    v_text := 'no error';
  EXCEPTION WHEN OTHERS THEN
    v_text := SUBSTR(SQLERRM, 1, 9);
  END;
  SELECT status INTO v_status FROM flags WHERE flag_id = v_flag;
  v_actual := 'error=' || v_text || ' flag=' || v_status;
  ROLLBACK;
  tst_record('T07-01', 'pkg_klarify.resolve_flag', 'EDGE', 'Failure part-way: flag update undone', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('T07-01', 'pkg_klarify.resolve_flag', 'EDGE', 'Failure part-way: flag update undone', v_expected, SQLERRM);
END;
/

-- T07-02: SAVEPOINT: flag + failed resolution undone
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
  v_expected := 'flags_same=Y clip_same=Y';
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'PENDING' AND assigned_to IS NULL;
  SELECT COUNT(*) INTO v_before FROM flags;
  SELECT status INTO v_text FROM clips WHERE clip_id = v_clip;
  SAVEPOINT sp_admin_unit;
  prc_flag_clip(v_clip, tst_user_id('contrib04'), 'MISMATCH', 'Text does not match', v_flag);   -- step 1 works
  BEGIN
    pkg_klarify.resolve_flag(v_flag, tst_user_id('rev01'), 'RETURNED', v_status); -- step 2 fails
  EXCEPTION WHEN OTHERS THEN
    ROLLBACK TO sp_admin_unit;                                     -- undo the whole unit
  END;
  SELECT COUNT(*) INTO v_after FROM flags;
  SELECT status INTO v_status FROM clips WHERE clip_id = v_clip;
  v_actual := 'flags_same=' || CASE WHEN v_after = v_before THEN 'Y' ELSE 'N' END
           || ' clip_same=' || CASE WHEN v_status = v_text THEN 'Y' ELSE 'N' END;
  ROLLBACK;
  tst_record('T07-02', 'caller unit', 'EDGE', 'SAVEPOINT: flag + failed resolution undone', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('T07-02', 'caller unit', 'EDGE', 'SAVEPOINT: flag + failed resolution undone', v_expected, SQLERRM);
END;
/

-- T07-03: ROLLBACK undoes an uncommitted correction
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
  v_expected := 'versions_same=Y';
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'PENDING' AND assigned_to IS NULL;
  SELECT COUNT(*) INTO v_before FROM transcript_versions;
  SELECT original_text INTO v_text FROM transcripts WHERE clip_id = v_clip;
  prc_submit_correction(v_clip, tst_user_id('contrib05'), v_text, NULL, v_ver_no);
  ROLLBACK;
  SELECT COUNT(*) INTO v_after FROM transcript_versions;
  v_actual := 'versions_same=' || CASE WHEN v_after = v_before THEN 'Y' ELSE 'N' END;
  tst_record('T07-03', 'caller unit', 'NORMAL', 'ROLLBACK undoes an uncommitted correction', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('T07-03', 'caller unit', 'NORMAL', 'ROLLBACK undoes an uncommitted correction', v_expected, SQLERRM);
END;
/

-- T07-04: COMMIT makes an assignment permanent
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
  v_expected := 'committed=5 after_rollback=5';
  SELECT COUNT(*) INTO v_before FROM clips WHERE assigned_to = tst_user_id('contrib08');
  v_n := 5;
  prc_assign_pending_clips(tst_user_id('contrib08'), v_n);
  COMMIT;
  ROLLBACK;   -- has nothing left to undo
  SELECT COUNT(*) INTO v_after FROM clips WHERE assigned_to = tst_user_id('contrib08');
  v_actual := 'committed=' || v_n || ' after_rollback=' || (v_after - v_before);
  -- Clean-up: remove the committed test assignment (contrib08 keeps only its original clips)
  UPDATE clips SET assigned_to = NULL
  WHERE  assigned_to = tst_user_id('contrib08') AND MOD(clip_id, 50) <> 1;
  COMMIT;
  tst_record('T07-04', 'caller unit', 'NORMAL', 'COMMIT makes an assignment permanent', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('T07-04', 'caller unit', 'NORMAL', 'COMMIT makes an assignment permanent', v_expected, SQLERRM);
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
WHERE  test_id LIKE 'T07%'
ORDER  BY test_id;

SHOW CON_NAME
