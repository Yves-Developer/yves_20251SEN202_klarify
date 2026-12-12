/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 08_prc_review_version.sql - record a review decision
*/

SET ECHO ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- A reviewer approves or rejects the latest version of a clip.
-- Two approvals approve the clip (rule 1); a reviewer cannot review their own work (rule 2).
CREATE OR REPLACE PROCEDURE prc_review_version (
  p_version_id  IN  transcript_versions.version_id%TYPE,
  p_reviewer_id IN  users.user_id%TYPE,
  p_decision    IN  reviews.decision%TYPE,
  p_comment     IN  reviews.comment_text%TYPE,
  p_new_status  OUT clips.status%TYPE
) IS
  v_decision      reviews.decision%TYPE := UPPER(TRIM(p_decision));
  v_role          users.role%TYPE;
  v_active        users.is_active%TYPE;
  v_version       transcript_versions%ROWTYPE;
  v_latest_no     transcript_versions.version_no%TYPE;
  v_clip_id       clips.clip_id%TYPE;
  v_clip_code     clips.clip_code%TYPE;
  v_status        clips.status%TYPE;
  v_missing       VARCHAR2(60);
BEGIN
  SAVEPOINT sp_review_version;

  IF v_decision IS NULL OR v_decision NOT IN ('APPROVED', 'REJECTED') THEN
    RAISE_APPLICATION_ERROR(-20009, 'Decision must be APPROVED or REJECTED');
  END IF;
  IF v_decision = 'REJECTED' AND TRIM(p_comment) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20009, 'A rejection needs a comment');
  END IF;

  -- The reviewer must be an active REVIEWER
  v_missing := 'User ' || p_reviewer_id;
  SELECT role, is_active INTO v_role, v_active
  FROM   users
  WHERE  user_id = p_reviewer_id;

  IF v_active <> 'Y' THEN
    RAISE_APPLICATION_ERROR(-20004, 'User ' || p_reviewer_id || ' is not active');
  END IF;
  IF v_role <> pkg_klarify.c_role_reviewer THEN
    RAISE_APPLICATION_ERROR(-20005, 'Only REVIEWER users can review');
  END IF;

  -- The version, its clip and the clip's status
  v_missing := 'Version ' || p_version_id;
  SELECT * INTO v_version
  FROM   transcript_versions
  WHERE  version_id = p_version_id;

  SELECT c.clip_id, c.clip_code, c.status
  INTO   v_clip_id, v_clip_code, v_status
  FROM   clips c
  JOIN   transcripts t ON t.clip_id = c.clip_id
  WHERE  t.transcript_id = v_version.transcript_id
  FOR UPDATE OF c.status;

  IF v_version.edited_by = p_reviewer_id THEN
    RAISE_APPLICATION_ERROR(-20001, 'Reviewer ' || p_reviewer_id
      || ' cannot review a version they edited');
  END IF;

  SELECT MAX(version_no) INTO v_latest_no
  FROM   transcript_versions
  WHERE  transcript_id = v_version.transcript_id;

  IF v_version.version_no < v_latest_no THEN
    RAISE_APPLICATION_ERROR(-20007, 'Version ' || p_version_id || ' is not the latest version of clip '
      || v_clip_code);
  END IF;
  IF v_status <> pkg_klarify.c_in_review THEN
    RAISE_APPLICATION_ERROR(-20003, 'Clip ' || v_clip_code || ' is ' || v_status
      || ' and is not waiting for review');
  END IF;

  INSERT INTO reviews (version_id, reviewer_id, decision, comment_text)
  VALUES (p_version_id, p_reviewer_id, v_decision, TRIM(p_comment));

  -- Decide the clip's new status
  IF v_decision = 'REJECTED' THEN
    p_new_status := pkg_klarify.c_needs_rework;
  ELSIF fn_approval_count(p_version_id) >= pkg_klarify.c_approvals_needed THEN
    p_new_status := pkg_klarify.c_approved;
  ELSE
    p_new_status := pkg_klarify.c_in_review;
  END IF;

  UPDATE clips
  SET    status      = p_new_status,
         assigned_to = CASE WHEN p_new_status = pkg_klarify.c_needs_rework
                            THEN v_version.edited_by ELSE assigned_to END
  WHERE  clip_id = v_clip_id;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_review_version;
    p_new_status := NULL;
    RAISE_APPLICATION_ERROR(-20012, v_missing || ' does not exist');
  WHEN DUP_VAL_ON_INDEX THEN
    ROLLBACK TO sp_review_version;
    p_new_status := NULL;
    RAISE_APPLICATION_ERROR(-20011, 'Reviewer ' || p_reviewer_id || ' has already reviewed version '
      || p_version_id);
  WHEN OTHERS THEN
    ROLLBACK TO sp_review_version;
    p_new_status := NULL;
    RAISE;
END prc_review_version;
/

SHOW ERRORS PROCEDURE prc_review_version
