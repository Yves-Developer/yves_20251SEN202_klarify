/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 06_test_pkg_klarify.sql - tests for pkg_klarify (resolve_flag, export_approved_dataset)
*/

SET ECHO OFF
SET FEEDBACK OFF
SET SERVEROUTPUT ON
SET LINESIZE 220
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- K06-01: resolve_flag RETURNED: clip back to PENDING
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
  v_expected := 'status=PENDING flag=RESOLVED';
  SELECT MIN(flag_id) INTO v_flag FROM flags WHERE status = 'OPEN';
  SELECT clip_id INTO v_clip FROM flags WHERE flag_id = v_flag;
  pkg_klarify.resolve_flag(v_flag, tst_user_id('admin01'), 'RETURNED', v_status);
  SELECT status INTO v_text FROM flags WHERE flag_id = v_flag;
  v_actual := 'status=' || v_status || ' flag=' || v_text;
  tst_record('K06-01', 'pkg_klarify', 'NORMAL', 'resolve_flag RETURNED: clip back to PENDING', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('K06-01', 'pkg_klarify', 'NORMAL', 'resolve_flag RETURNED: clip back to PENDING', v_expected, SQLERRM);
END;
/

-- K06-02: resolve_flag ARCHIVED: clip ARCHIVED (rule 5)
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
  v_expected := 'status=ARCHIVED';
  SELECT MIN(flag_id) INTO v_flag FROM flags WHERE status = 'OPEN';
  SELECT clip_id INTO v_clip FROM flags WHERE flag_id = v_flag;
  pkg_klarify.resolve_flag(v_flag, tst_user_id('admin02'), 'archived', v_status);
  SELECT status INTO v_status FROM clips WHERE clip_id = v_clip;
  v_actual := 'status=' || v_status;
  tst_record('K06-02', 'pkg_klarify', 'NORMAL', 'resolve_flag ARCHIVED: clip ARCHIVED (rule 5)', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('K06-02', 'pkg_klarify', 'NORMAL', 'resolve_flag ARCHIVED: clip ARCHIVED (rule 5)', v_expected, SQLERRM);
END;
/

-- K06-03: resolve_flag on a resolved flag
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
  v_expected := 'ORA-20008';
  SELECT MIN(flag_id) INTO v_flag FROM flags WHERE status = 'RESOLVED';
  pkg_klarify.resolve_flag(v_flag, tst_user_id('admin01'), 'RETURNED', v_status);
  v_actual := 'status=' || v_status;
  tst_record('K06-03', 'pkg_klarify', 'INVALID', 'resolve_flag on a resolved flag', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('K06-03', 'pkg_klarify', 'INVALID', 'resolve_flag on a resolved flag', v_expected, SQLERRM);
END;
/

-- K06-04: resolve_flag by a REVIEWER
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
  SELECT MIN(flag_id) INTO v_flag FROM flags WHERE status = 'OPEN';
  SELECT clip_id INTO v_clip FROM flags WHERE flag_id = v_flag;
  pkg_klarify.resolve_flag(v_flag, tst_user_id('rev01'), 'RETURNED', v_status);
  v_actual := 'status=' || v_status;
  tst_record('K06-04', 'pkg_klarify', 'INVALID', 'resolve_flag by a REVIEWER', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('K06-04', 'pkg_klarify', 'INVALID', 'resolve_flag by a REVIEWER', v_expected, SQLERRM);
END;
/

-- K06-05: Denied attempt kept in AUDIT_LOG (private log_action)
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
  v_expected := 'denied_rows_added=1';
  SELECT MIN(flag_id) INTO v_flag FROM flags WHERE status = 'OPEN';
  SELECT clip_id INTO v_clip FROM flags WHERE flag_id = v_flag;
  SELECT COUNT(*) INTO v_before FROM audit_log WHERE action = 'DENIED';
  BEGIN
    pkg_klarify.resolve_flag(v_flag, tst_user_id('rev02'), 'RETURNED', v_status);
  EXCEPTION WHEN OTHERS THEN NULL;   -- the error itself is tested in K06-04
  END;
  ROLLBACK;
  SELECT COUNT(*) INTO v_after FROM audit_log WHERE action = 'DENIED';
  v_actual := 'denied_rows_added=' || (v_after - v_before);
  tst_record('K06-05', 'pkg_klarify', 'EDGE', 'Denied attempt kept in AUDIT_LOG (private log_action)', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('K06-05', 'pkg_klarify', 'EDGE', 'Denied attempt kept in AUDIT_LOG (private log_action)', v_expected, SQLERRM);
END;
/

-- K06-06: Unknown resolution DELETE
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
  SELECT MIN(flag_id) INTO v_flag FROM flags WHERE status = 'OPEN';
  SELECT clip_id INTO v_clip FROM flags WHERE flag_id = v_flag;
  pkg_klarify.resolve_flag(v_flag, tst_user_id('admin01'), 'DELETE', v_status);
  v_actual := 'status=' || v_status;
  tst_record('K06-06', 'pkg_klarify', 'INVALID', 'Unknown resolution DELETE', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('K06-06', 'pkg_klarify', 'INVALID', 'Unknown resolution DELETE', v_expected, SQLERRM);
END;
/

-- K06-07: Flag that does not exist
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
  pkg_klarify.resolve_flag(999999, tst_user_id('admin01'), 'RETURNED', v_status);
  v_actual := 'status=' || v_status;
  tst_record('K06-07', 'pkg_klarify', 'INVALID', 'Flag that does not exist', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('K06-07', 'pkg_klarify', 'INVALID', 'Flag that does not exist', v_expected, SQLERRM);
END;
/

-- K06-08: Export 5 approved clips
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
  v_expected := 'rows=5';
  pkg_klarify.export_approved_dataset(5, v_n);
  v_actual := 'rows=' || v_n;
  tst_record('K06-08', 'pkg_klarify', 'NORMAL', 'Export 5 approved clips', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('K06-08', 'pkg_klarify', 'NORMAL', 'Export 5 approved clips', v_expected, SQLERRM);
END;
/

-- K06-09: Export limit above the dataset size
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
  v_expected := 'rows=' || v_before;
  SELECT COUNT(*) INTO v_before FROM vw_approved_dataset;
  v_expected := 'rows=' || v_before;
  DBMS_OUTPUT.DISABLE;
  pkg_klarify.export_approved_dataset(100000, v_n);
  DBMS_OUTPUT.ENABLE(NULL);
  v_actual := 'rows=' || v_n;
  tst_record('K06-09', 'pkg_klarify', 'EDGE', 'Export limit above the dataset size', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('K06-09', 'pkg_klarify', 'EDGE', 'Export limit above the dataset size', v_expected, SQLERRM);
END;
/

-- K06-10: Export with a maximum of 0 rows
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
  pkg_klarify.export_approved_dataset(0, v_n);
  v_actual := 'rows=' || v_n;
  tst_record('K06-10', 'pkg_klarify', 'INVALID', 'Export with a maximum of 0 rows', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('K06-10', 'pkg_klarify', 'INVALID', 'Export with a maximum of 0 rows', v_expected, SQLERRM);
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
WHERE  test_id LIKE 'K06%'
ORDER  BY test_id;

SHOW CON_NAME
