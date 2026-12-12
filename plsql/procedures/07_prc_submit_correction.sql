/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 07_prc_submit_correction.sql - save a new transcript version
*/

SET ECHO ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- A contributor corrects a clip: a new version is saved and the clip goes to review
CREATE OR REPLACE PROCEDURE prc_submit_correction (
  p_clip_id     IN  clips.clip_id%TYPE,
  p_editor_id   IN  users.user_id%TYPE,
  p_new_text    IN  transcript_versions.corrected_text%TYPE,
  p_error_code  IN  error_types.code%TYPE,
  p_version_no  OUT transcript_versions.version_no%TYPE
) IS
  v_role          users.role%TYPE;
  v_active        users.is_active%TYPE;
  v_clip_code     clips.clip_code%TYPE;
  v_status        clips.status%TYPE;
  v_transcript_id transcripts.transcript_id%TYPE;
  v_error_type_id error_types.error_type_id%TYPE;
  v_text          transcript_versions.corrected_text%TYPE;
  v_missing       VARCHAR2(60);
  v_code          NUMBER := -20012;
BEGIN
  SAVEPOINT sp_submit_correction;

  -- The editor must be an active contributor
  v_missing := 'User ' || p_editor_id;
  SELECT role, is_active INTO v_role, v_active
  FROM   users
  WHERE  user_id = p_editor_id;

  IF v_active <> 'Y' THEN
    RAISE_APPLICATION_ERROR(-20004, 'User ' || p_editor_id || ' is not active');
  END IF;
  IF v_role <> pkg_klarify.c_role_contributor THEN
    RAISE_APPLICATION_ERROR(-20005, 'Only CONTRIBUTOR users can submit corrections');
  END IF;

  -- The clip must be open for editing (business rule 3)
  v_missing := 'Clip ' || p_clip_id;
  SELECT c.clip_code, c.status, t.transcript_id
  INTO   v_clip_code, v_status, v_transcript_id
  FROM   clips c
  JOIN   transcripts t ON t.clip_id = c.clip_id
  WHERE  c.clip_id = p_clip_id
  FOR UPDATE OF c.status;

  IF v_status IN (pkg_klarify.c_approved, pkg_klarify.c_archived) THEN
    RAISE_APPLICATION_ERROR(-20002, 'Clip ' || v_clip_code || ' is ' || v_status
      || ' and cannot be edited');
  END IF;
  IF fn_is_valid_status_change(v_status, pkg_klarify.c_in_review) = 'N' THEN
    RAISE_APPLICATION_ERROR(-20003, 'Clip ' || v_clip_code || ' cannot move from '
      || v_status || ' to ' || pkg_klarify.c_in_review);
  END IF;

  -- The error type is optional, but must exist if given
  IF p_error_code IS NOT NULL THEN
    v_missing := 'Error type ' || UPPER(TRIM(p_error_code));
    v_code    := -20006;
    SELECT error_type_id INTO v_error_type_id
    FROM   error_types
    WHERE  code = UPPER(TRIM(p_error_code));
  END IF;

  -- Clean the text and make sure it really changes something
  v_text := fn_normalize_text(p_new_text);
  IF v_text = fn_current_text(p_clip_id) THEN
    RAISE_APPLICATION_ERROR(-20010, 'The correction does not change the text of clip ' || v_clip_code);
  END IF;

  SELECT NVL(MAX(version_no), 0) + 1 INTO p_version_no
  FROM   transcript_versions
  WHERE  transcript_id = v_transcript_id;

  INSERT INTO transcript_versions (transcript_id, version_no, corrected_text, edited_by, error_type_id)
  VALUES (v_transcript_id, p_version_no, v_text, p_editor_id, v_error_type_id);

  UPDATE clips
  SET    status = pkg_klarify.c_in_review
  WHERE  clip_id = p_clip_id;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_submit_correction;
    p_version_no := NULL;
    IF v_code = -20006 THEN
      RAISE_APPLICATION_ERROR(-20006, 'Unknown error type: ' || UPPER(TRIM(p_error_code)));
    ELSE
      RAISE_APPLICATION_ERROR(-20012, v_missing || ' does not exist');
    END IF;
  WHEN DUP_VAL_ON_INDEX THEN
    ROLLBACK TO sp_submit_correction;
    p_version_no := NULL;
    RAISE_APPLICATION_ERROR(-20011, 'Another correction of clip ' || v_clip_code
      || ' was saved at the same time; please try again');
  WHEN OTHERS THEN
    ROLLBACK TO sp_submit_correction;
    p_version_no := NULL;
    RAISE;
END prc_submit_correction;
/

SHOW ERRORS PROCEDURE prc_submit_correction
