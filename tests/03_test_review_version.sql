/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 03_test_review_version.sql - tests for prc_review_version
*/

SET ECHO OFF
SET FEEDBACK OFF
SET SERVEROUTPUT ON
SET LINESIZE 220
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- P08-01: First approval of a new version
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
  v_expected := 'status=IN_REVIEW approvals=1';
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'PENDING' AND assigned_to IS NULL;
  SELECT original_text INTO v_text FROM transcripts WHERE clip_id = v_clip;
  prc_submit_correction(v_clip, tst_user_id('contrib03'), v_text, NULL, v_ver_no);
  SELECT v.version_id INTO v_version
  FROM   transcripts t JOIN transcript_versions v ON v.transcript_id = t.transcript_id
  WHERE  t.clip_id = v_clip
  AND    v.version_no = (SELECT MAX(version_no) FROM transcript_versions WHERE transcript_id = t.transcript_id);
  prc_review_version(v_version, tst_user_id('rev01'), 'APPROVED', NULL, v_status);
  v_actual := 'status=' || v_status || ' approvals=' || fn_approval_count(v_version);
  tst_record('P08-01', 'prc_review_version', 'NORMAL', 'First approval of a new version', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P08-01', 'prc_review_version', 'NORMAL', 'First approval of a new version', v_expected, SQLERRM);
END;
/

-- P08-02: Second approval reaches the limit of 2 (rule 1)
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
  v_expected := 'status=APPROVED approvals=2';
  SELECT MIN(c.clip_id) INTO v_clip
  FROM   clips c
  WHERE  c.status = 'IN_REVIEW'
  AND    (SELECT COUNT(*) FROM reviews r JOIN transcript_versions v ON v.version_id = r.version_id
          JOIN transcripts t ON t.transcript_id = v.transcript_id
          WHERE t.clip_id = c.clip_id AND r.decision = 'APPROVED') = 1;
  SELECT v.version_id INTO v_version
  FROM   transcripts t JOIN transcript_versions v ON v.transcript_id = t.transcript_id
  WHERE  t.clip_id = v_clip
  AND    v.version_no = (SELECT MAX(version_no) FROM transcript_versions WHERE transcript_id = t.transcript_id);
  SELECT MIN(u.user_id) INTO v_user
  FROM   users u
  WHERE  u.role = 'REVIEWER'
  AND    NOT EXISTS (SELECT 1 FROM reviews r WHERE r.version_id = v_version AND r.reviewer_id = u.user_id);
  prc_review_version(v_version, v_user, 'approved', NULL, v_status);
  v_actual := 'status=' || v_status || ' approvals=' || fn_approval_count(v_version);
  tst_record('P08-02', 'prc_review_version', 'EDGE', 'Second approval reaches the limit of 2 (rule 1)', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P08-02', 'prc_review_version', 'EDGE', 'Second approval reaches the limit of 2 (rule 1)', v_expected, SQLERRM);
END;
/

-- P08-03: Rejection with a comment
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
  v_expected := 'status=NEEDS_REWORK';
  SELECT MIN(c.clip_id) INTO v_clip
  FROM   clips c
  WHERE  c.status = 'IN_REVIEW'
  AND    (SELECT COUNT(*) FROM reviews r JOIN transcript_versions v ON v.version_id = r.version_id
          JOIN transcripts t ON t.transcript_id = v.transcript_id
          WHERE t.clip_id = c.clip_id AND r.decision = 'APPROVED') = 1;
  SELECT v.version_id INTO v_version
  FROM   transcripts t JOIN transcript_versions v ON v.transcript_id = t.transcript_id
  WHERE  t.clip_id = v_clip
  AND    v.version_no = (SELECT MAX(version_no) FROM transcript_versions WHERE transcript_id = t.transcript_id);
  SELECT MIN(u.user_id) INTO v_user
  FROM   users u
  WHERE  u.role = 'REVIEWER'
  AND    NOT EXISTS (SELECT 1 FROM reviews r WHERE r.version_id = v_version AND r.reviewer_id = u.user_id);
  prc_review_version(v_version, v_user, 'REJECTED', 'Izina ntiryanditse neza', v_status);
  v_actual := 'status=' || v_status;
  tst_record('P08-03', 'prc_review_version', 'NORMAL', 'Rejection with a comment', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P08-03', 'prc_review_version', 'NORMAL', 'Rejection with a comment', v_expected, SQLERRM);
END;
/

-- P08-04: Rejection without a comment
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
  SELECT MIN(c.clip_id) INTO v_clip
  FROM   clips c
  WHERE  c.status = 'IN_REVIEW'
  AND    (SELECT COUNT(*) FROM reviews r JOIN transcript_versions v ON v.version_id = r.version_id
          JOIN transcripts t ON t.transcript_id = v.transcript_id
          WHERE t.clip_id = c.clip_id AND r.decision = 'APPROVED') = 1;
  SELECT v.version_id INTO v_version
  FROM   transcripts t JOIN transcript_versions v ON v.transcript_id = t.transcript_id
  WHERE  t.clip_id = v_clip
  AND    v.version_no = (SELECT MAX(version_no) FROM transcript_versions WHERE transcript_id = t.transcript_id);
  SELECT MIN(u.user_id) INTO v_user
  FROM   users u
  WHERE  u.role = 'REVIEWER'
  AND    NOT EXISTS (SELECT 1 FROM reviews r WHERE r.version_id = v_version AND r.reviewer_id = u.user_id);
  prc_review_version(v_version, v_user, 'REJECTED', NULL, v_status);
  v_actual := 'status=' || v_status;
  tst_record('P08-04', 'prc_review_version', 'INVALID', 'Rejection without a comment', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P08-04', 'prc_review_version', 'INVALID', 'Rejection without a comment', v_expected, SQLERRM);
END;
/

-- P08-05: Unknown decision MAYBE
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
  SELECT MIN(c.clip_id) INTO v_clip
  FROM   clips c
  WHERE  c.status = 'IN_REVIEW'
  AND    (SELECT COUNT(*) FROM reviews r JOIN transcript_versions v ON v.version_id = r.version_id
          JOIN transcripts t ON t.transcript_id = v.transcript_id
          WHERE t.clip_id = c.clip_id AND r.decision = 'APPROVED') = 1;
  SELECT v.version_id INTO v_version
  FROM   transcripts t JOIN transcript_versions v ON v.transcript_id = t.transcript_id
  WHERE  t.clip_id = v_clip
  AND    v.version_no = (SELECT MAX(version_no) FROM transcript_versions WHERE transcript_id = t.transcript_id);
  SELECT MIN(u.user_id) INTO v_user
  FROM   users u
  WHERE  u.role = 'REVIEWER'
  AND    NOT EXISTS (SELECT 1 FROM reviews r WHERE r.version_id = v_version AND r.reviewer_id = u.user_id);
  prc_review_version(v_version, v_user, 'MAYBE', NULL, v_status);
  v_actual := 'status=' || v_status;
  tst_record('P08-05', 'prc_review_version', 'INVALID', 'Unknown decision MAYBE', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P08-05', 'prc_review_version', 'INVALID', 'Unknown decision MAYBE', v_expected, SQLERRM);
END;
/

-- P08-06: Same reviewer reviews twice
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
  v_expected := 'ORA-20011';
  SELECT MIN(c.clip_id) INTO v_clip
  FROM   clips c
  WHERE  c.status = 'IN_REVIEW'
  AND    (SELECT COUNT(*) FROM reviews r JOIN transcript_versions v ON v.version_id = r.version_id
          JOIN transcripts t ON t.transcript_id = v.transcript_id
          WHERE t.clip_id = c.clip_id AND r.decision = 'APPROVED') = 1;
  SELECT v.version_id INTO v_version
  FROM   transcripts t JOIN transcript_versions v ON v.transcript_id = t.transcript_id
  WHERE  t.clip_id = v_clip
  AND    v.version_no = (SELECT MAX(version_no) FROM transcript_versions WHERE transcript_id = t.transcript_id);
  SELECT reviewer_id INTO v_user FROM reviews WHERE version_id = v_version AND decision = 'APPROVED';
  prc_review_version(v_version, v_user, 'APPROVED', NULL, v_status);
  v_actual := 'status=' || v_status;
  tst_record('P08-06', 'prc_review_version', 'INVALID', 'Same reviewer reviews twice', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P08-06', 'prc_review_version', 'INVALID', 'Same reviewer reviews twice', v_expected, SQLERRM);
END;
/

-- P08-07: Review an old version (not the latest)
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
  v_expected := 'ORA-20007';
  SELECT MIN(v1.version_id) INTO v_version
  FROM   transcript_versions v1
  WHERE  v1.version_no = 1
  AND    EXISTS (SELECT 1 FROM transcript_versions v2
                 WHERE v2.transcript_id = v1.transcript_id AND v2.version_no = 2);
  prc_review_version(v_version, tst_user_id('rev03'), 'APPROVED', NULL, v_status);
  v_actual := 'status=' || v_status;
  tst_record('P08-07', 'prc_review_version', 'INVALID', 'Review an old version (not the latest)', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P08-07', 'prc_review_version', 'INVALID', 'Review an old version (not the latest)', v_expected, SQLERRM);
END;
/

-- P08-08: Clip is APPROVED, not waiting for review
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
  SELECT v.version_id INTO v_version
  FROM   transcripts t JOIN transcript_versions v ON v.transcript_id = t.transcript_id
  WHERE  t.clip_id = v_clip
  AND    v.version_no = (SELECT MAX(version_no) FROM transcript_versions WHERE transcript_id = t.transcript_id);
  SELECT MIN(u.user_id) INTO v_user
  FROM   users u
  WHERE  u.role = 'REVIEWER'
  AND    NOT EXISTS (SELECT 1 FROM reviews r WHERE r.version_id = v_version AND r.reviewer_id = u.user_id);
  prc_review_version(v_version, v_user, 'APPROVED', NULL, v_status);
  v_actual := 'status=' || v_status;
  tst_record('P08-08', 'prc_review_version', 'INVALID', 'Clip is APPROVED, not waiting for review', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P08-08', 'prc_review_version', 'INVALID', 'Clip is APPROVED, not waiting for review', v_expected, SQLERRM);
END;
/

-- P08-09: A CONTRIBUTOR tries to review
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
  SELECT MIN(c.clip_id) INTO v_clip
  FROM   clips c
  WHERE  c.status = 'IN_REVIEW'
  AND    (SELECT COUNT(*) FROM reviews r JOIN transcript_versions v ON v.version_id = r.version_id
          JOIN transcripts t ON t.transcript_id = v.transcript_id
          WHERE t.clip_id = c.clip_id AND r.decision = 'APPROVED') = 1;
  SELECT v.version_id INTO v_version
  FROM   transcripts t JOIN transcript_versions v ON v.transcript_id = t.transcript_id
  WHERE  t.clip_id = v_clip
  AND    v.version_no = (SELECT MAX(version_no) FROM transcript_versions WHERE transcript_id = t.transcript_id);
  prc_review_version(v_version, tst_user_id('contrib05'), 'APPROVED', NULL, v_status);
  v_actual := 'status=' || v_status;
  tst_record('P08-09', 'prc_review_version', 'INVALID', 'A CONTRIBUTOR tries to review', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P08-09', 'prc_review_version', 'INVALID', 'A CONTRIBUTOR tries to review', v_expected, SQLERRM);
END;
/

-- P08-10: Version that does not exist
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
  prc_review_version(999999, tst_user_id('rev01'), 'APPROVED', NULL, v_status);
  v_actual := 'status=' || v_status;
  tst_record('P08-10', 'prc_review_version', 'INVALID', 'Version that does not exist', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P08-10', 'prc_review_version', 'INVALID', 'Version that does not exist', v_expected, SQLERRM);
END;
/

-- P08-11: Self-review by a promoted contributor (rule 2)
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
  v_expected := 'ORA-20001';
  SELECT MIN(c.clip_id) INTO v_clip
  FROM   clips c
  WHERE  c.status = 'IN_REVIEW'
  AND    (SELECT COUNT(*) FROM reviews r JOIN transcript_versions v ON v.version_id = r.version_id
          JOIN transcripts t ON t.transcript_id = v.transcript_id
          WHERE t.clip_id = c.clip_id AND r.decision = 'APPROVED') = 1;
  SELECT v.version_id INTO v_version
  FROM   transcripts t JOIN transcript_versions v ON v.transcript_id = t.transcript_id
  WHERE  t.clip_id = v_clip
  AND    v.version_no = (SELECT MAX(version_no) FROM transcript_versions WHERE transcript_id = t.transcript_id);
  SELECT edited_by INTO v_user FROM transcript_versions WHERE version_id = v_version;
  UPDATE users SET role = 'REVIEWER' WHERE user_id = v_user;
  prc_review_version(v_version, v_user, 'APPROVED', NULL, v_status);
  v_actual := 'status=' || v_status;
  tst_record('P08-11', 'prc_review_version', 'INVALID', 'Self-review by a promoted contributor (rule 2)', v_expected, v_actual);
EXCEPTION WHEN OTHERS THEN
  tst_record('P08-11', 'prc_review_version', 'INVALID', 'Self-review by a promoted contributor (rule 2)', v_expected, SQLERRM);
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
WHERE  test_id LIKE 'P08%'
ORDER  BY test_id;

SHOW CON_NAME
