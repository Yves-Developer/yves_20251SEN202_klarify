/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 01_test_functions.sql - tests for the four functions
*/

SET ECHO OFF
SET FEEDBACK OFF
SET SERVEROUTPUT ON
SET LINESIZE 220
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- fn_normalize_text ------------------------------------------------------
BEGIN
  tst_record('F02-01', 'fn_normalize_text', 'NORMAL', 'Double space, no capital, no full stop',
             'Iyo nzu ni nto.', fn_normalize_text('iyo  nzu ni nto'));
EXCEPTION WHEN OTHERS THEN
  tst_record('F02-01', 'fn_normalize_text', 'NORMAL', 'Double space, no capital, no full stop', 'Iyo nzu ni nto.', SQLERRM);
END;
/
BEGIN
  tst_record('F02-02', 'fn_normalize_text', 'EDGE', 'Question mark kept, no full stop added',
             'Ni nde?', fn_normalize_text('ni nde?'));
EXCEPTION WHEN OTHERS THEN
  tst_record('F02-02', 'fn_normalize_text', 'EDGE', 'Question mark kept, no full stop added', 'Ni nde?', SQLERRM);
END;
/
BEGIN
  tst_record('F02-03', 'fn_normalize_text', 'EDGE', '499 characters: full stop makes 500',
             'length=500', 'length=' || LENGTH(fn_normalize_text(RPAD('a', 499, 'a'))));
EXCEPTION WHEN OTHERS THEN
  tst_record('F02-03', 'fn_normalize_text', 'EDGE', '499 characters: full stop makes 500', 'length=500', SQLERRM);
END;
/
BEGIN
  tst_record('F02-04', 'fn_normalize_text', 'EDGE', '500 characters: no room for full stop',
             'ORA-20009', fn_normalize_text(RPAD('a', 500, 'a')));
EXCEPTION WHEN OTHERS THEN
  tst_record('F02-04', 'fn_normalize_text', 'EDGE', '500 characters: no room for full stop', 'ORA-20009', SQLERRM);
END;
/
BEGIN
  tst_record('F02-05', 'fn_normalize_text', 'INVALID', 'Text with spaces only',
             'ORA-20009', fn_normalize_text('   '));
EXCEPTION WHEN OTHERS THEN
  tst_record('F02-05', 'fn_normalize_text', 'INVALID', 'Text with spaces only', 'ORA-20009', SQLERRM);
END;
/

-- fn_approval_count ------------------------------------------------------
DECLARE
  v_version transcript_versions.version_id%TYPE;
BEGIN
  SELECT MIN(version_id) INTO v_version
  FROM  (SELECT version_id FROM reviews WHERE decision = 'APPROVED'
         GROUP BY version_id HAVING COUNT(*) = 2);
  tst_record('F03-01', 'fn_approval_count', 'NORMAL', 'Version with two approvals',
             'approvals=2', 'approvals=' || fn_approval_count(v_version));
EXCEPTION WHEN OTHERS THEN
  tst_record('F03-01', 'fn_approval_count', 'NORMAL', 'Version with two approvals', 'approvals=2', SQLERRM);
END;
/
DECLARE
  v_version transcript_versions.version_id%TYPE;
BEGIN
  SELECT MIN(v.version_id) INTO v_version
  FROM   transcript_versions v
  WHERE  NOT EXISTS (SELECT 1 FROM reviews r WHERE r.version_id = v.version_id AND r.decision = 'APPROVED');
  tst_record('F03-02', 'fn_approval_count', 'EDGE', 'Version with only a rejection',
             'approvals=0', 'approvals=' || fn_approval_count(v_version));
EXCEPTION WHEN OTHERS THEN
  tst_record('F03-02', 'fn_approval_count', 'EDGE', 'Version with only a rejection', 'approvals=0', SQLERRM);
END;
/
BEGIN
  tst_record('F03-03', 'fn_approval_count', 'INVALID', 'Version that does not exist',
             'ORA-20012', 'approvals=' || fn_approval_count(999999));
EXCEPTION WHEN OTHERS THEN
  tst_record('F03-03', 'fn_approval_count', 'INVALID', 'Version that does not exist', 'ORA-20012', SQLERRM);
END;
/

-- fn_is_valid_status_change ----------------------------------------------
BEGIN
  tst_record('F04-01', 'fn_is_valid_status_change', 'NORMAL', 'PENDING to IN_REVIEW',
             'Y', fn_is_valid_status_change('PENDING', 'IN_REVIEW'));
EXCEPTION WHEN OTHERS THEN
  tst_record('F04-01', 'fn_is_valid_status_change', 'NORMAL', 'PENDING to IN_REVIEW', 'Y', SQLERRM);
END;
/
BEGIN
  tst_record('F04-02', 'fn_is_valid_status_change', 'EDGE', 'APPROVED is final: APPROVED to IN_REVIEW',
             'N', fn_is_valid_status_change('APPROVED', 'IN_REVIEW'));
EXCEPTION WHEN OTHERS THEN
  tst_record('F04-02', 'fn_is_valid_status_change', 'EDGE', 'APPROVED is final: APPROVED to IN_REVIEW', 'N', SQLERRM);
END;
/
BEGIN
  tst_record('F04-03', 'fn_is_valid_status_change', 'EDGE', 'New correction while IN_REVIEW',
             'Y', fn_is_valid_status_change('IN_REVIEW', 'IN_REVIEW'));
EXCEPTION WHEN OTHERS THEN
  tst_record('F04-03', 'fn_is_valid_status_change', 'EDGE', 'New correction while IN_REVIEW', 'Y', SQLERRM);
END;
/
BEGIN
  tst_record('F04-04', 'fn_is_valid_status_change', 'INVALID', 'Unknown status DONE',
             'ORA-20009', fn_is_valid_status_change('PENDING', 'DONE'));
EXCEPTION WHEN OTHERS THEN
  tst_record('F04-04', 'fn_is_valid_status_change', 'INVALID', 'Unknown status DONE', 'ORA-20009', SQLERRM);
END;
/

-- fn_current_text --------------------------------------------------------
DECLARE
  v_clip     clips.clip_id%TYPE;
  v_original transcripts.original_text%TYPE;
BEGIN
  SELECT MIN(clip_id) INTO v_clip FROM clips WHERE status = 'PENDING';
  SELECT original_text INTO v_original FROM transcripts WHERE clip_id = v_clip;
  tst_record('F05-01', 'fn_current_text', 'NORMAL', 'Clip without versions: original text',
             'same=Y', 'same=' || CASE WHEN fn_current_text(v_clip) = v_original THEN 'Y' ELSE 'N' END);
EXCEPTION WHEN OTHERS THEN
  tst_record('F05-01', 'fn_current_text', 'NORMAL', 'Clip without versions: original text', 'same=Y', SQLERRM);
END;
/
DECLARE
  v_clip  clips.clip_id%TYPE;
  v_text2 transcript_versions.corrected_text%TYPE;
BEGIN
  SELECT MIN(t.clip_id) INTO v_clip
  FROM   transcripts t JOIN transcript_versions v ON v.transcript_id = t.transcript_id
  WHERE  v.version_no = 2;
  SELECT v.corrected_text INTO v_text2
  FROM   transcripts t JOIN transcript_versions v ON v.transcript_id = t.transcript_id
  WHERE  t.clip_id = v_clip AND v.version_no = 2;
  tst_record('F05-02', 'fn_current_text', 'EDGE', 'Clip with two versions: version 2 text',
             'same=Y', 'same=' || CASE WHEN fn_current_text(v_clip) = v_text2 THEN 'Y' ELSE 'N' END);
EXCEPTION WHEN OTHERS THEN
  tst_record('F05-02', 'fn_current_text', 'EDGE', 'Clip with two versions: version 2 text', 'same=Y', SQLERRM);
END;
/
BEGIN
  tst_record('F05-03', 'fn_current_text', 'INVALID', 'Clip that does not exist',
             'ORA-20012', fn_current_text(999999));
EXCEPTION WHEN OTHERS THEN
  tst_record('F05-03', 'fn_current_text', 'INVALID', 'Clip that does not exist', 'ORA-20012', SQLERRM);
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
WHERE  test_id LIKE 'F%'
ORDER  BY test_id;

SHOW CON_NAME
