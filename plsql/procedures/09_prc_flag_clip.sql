/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 09_prc_flag_clip.sql - report a problem with a clip
*/

SET ECHO ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Any active user reports bad audio or text; the clip is put on hold as FLAGGED
CREATE OR REPLACE PROCEDURE prc_flag_clip (
  p_clip_id     IN  clips.clip_id%TYPE,
  p_user_id     IN  users.user_id%TYPE,
  p_error_code  IN  error_types.code%TYPE,
  p_reason      IN  flags.reason%TYPE,
  p_flag_id     OUT flags.flag_id%TYPE
) IS
  v_active        users.is_active%TYPE;
  v_clip_code     clips.clip_code%TYPE;
  v_status        clips.status%TYPE;
  v_error_type_id error_types.error_type_id%TYPE;
  v_missing       VARCHAR2(60);
  v_code          NUMBER := -20012;
BEGIN
  SAVEPOINT sp_flag_clip;

  IF TRIM(p_reason) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20009, 'A flag needs a reason');
  END IF;
  IF TRIM(p_error_code) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20009, 'A flag needs an error type');
  END IF;

  v_missing := 'User ' || p_user_id;
  SELECT is_active INTO v_active
  FROM   users
  WHERE  user_id = p_user_id;

  IF v_active <> 'Y' THEN
    RAISE_APPLICATION_ERROR(-20004, 'User ' || p_user_id || ' is not active');
  END IF;

  v_missing := 'Clip ' || p_clip_id;
  SELECT clip_code, status INTO v_clip_code, v_status
  FROM   clips
  WHERE  clip_id = p_clip_id
  FOR UPDATE;

  IF fn_is_valid_status_change(v_status, pkg_klarify.c_flagged) = 'N' THEN
    RAISE_APPLICATION_ERROR(-20003, 'Clip ' || v_clip_code || ' cannot move from '
      || v_status || ' to ' || pkg_klarify.c_flagged);
  END IF;

  v_code := -20006;
  SELECT error_type_id INTO v_error_type_id
  FROM   error_types
  WHERE  code = UPPER(TRIM(p_error_code));

  INSERT INTO flags (clip_id, flagged_by, error_type_id, reason)
  VALUES (p_clip_id, p_user_id, v_error_type_id, TRIM(p_reason))
  RETURNING flag_id INTO p_flag_id;

  UPDATE clips
  SET    status = pkg_klarify.c_flagged
  WHERE  clip_id = p_clip_id;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_flag_clip;
    p_flag_id := NULL;
    IF v_code = -20006 THEN
      RAISE_APPLICATION_ERROR(-20006, 'Unknown error type: ' || UPPER(TRIM(p_error_code)));
    ELSE
      RAISE_APPLICATION_ERROR(-20012, v_missing || ' does not exist');
    END IF;
  WHEN OTHERS THEN
    ROLLBACK TO sp_flag_clip;
    p_flag_id := NULL;
    RAISE;
END prc_flag_clip;
/

SHOW ERRORS PROCEDURE prc_flag_clip
