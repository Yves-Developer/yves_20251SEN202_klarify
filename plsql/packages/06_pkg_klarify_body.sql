/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 06_pkg_klarify_body.sql - package body: flag resolution, export, private helpers
*/

SET ECHO ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

CREATE OR REPLACE PACKAGE BODY pkg_klarify AS

  -- Private: records a denied action. Autonomous, so the record is kept
  -- even when the caller rolls back its own work.
  PROCEDURE log_action (
    p_user_id    IN audit_log.user_id%TYPE,
    p_table_name IN audit_log.table_name%TYPE,
    p_record_id  IN audit_log.record_id%TYPE,
    p_note       IN audit_log.new_value%TYPE
  ) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
  BEGIN
    INSERT INTO audit_log (user_id, table_name, record_id, action, new_value)
    VALUES (p_user_id, p_table_name, p_record_id, 'DENIED', p_note);
    COMMIT;
  END log_action;

  -- Private: changes a clip's status only if the workflow allows it
  PROCEDURE set_clip_status (
    p_clip_id    IN clips.clip_id%TYPE,
    p_new_status IN clips.status%TYPE
  ) IS
    v_status    clips.status%TYPE;
    v_clip_code clips.clip_code%TYPE;
  BEGIN
    SELECT status, clip_code INTO v_status, v_clip_code
    FROM   clips
    WHERE  clip_id = p_clip_id
    FOR UPDATE;

    IF fn_is_valid_status_change(v_status, p_new_status) = 'N' THEN
      RAISE_APPLICATION_ERROR(-20003, 'Clip ' || v_clip_code || ' cannot move from '
        || v_status || ' to ' || p_new_status);
    END IF;

    UPDATE clips
    SET    status      = p_new_status,
           assigned_to = CASE WHEN p_new_status = c_pending THEN NULL ELSE assigned_to END
    WHERE  clip_id = p_clip_id;
  END set_clip_status;

  PROCEDURE resolve_flag (
    p_flag_id     IN  flags.flag_id%TYPE,
    p_admin_id    IN  users.user_id%TYPE,
    p_resolution  IN  flags.resolution%TYPE,
    p_new_status  OUT clips.status%TYPE
  ) IS
    v_role       users.role%TYPE;
    v_active     users.is_active%TYPE;
    v_flag       flags%ROWTYPE;
    v_resolution flags.resolution%TYPE := UPPER(TRIM(p_resolution));
    v_missing    VARCHAR2(60);
  BEGIN
    SAVEPOINT sp_resolve_flag;

    IF v_resolution IS NULL OR v_resolution NOT IN ('RETURNED', 'ARCHIVED') THEN
      RAISE_APPLICATION_ERROR(-20009, 'Resolution must be RETURNED or ARCHIVED');
    END IF;

    v_missing := 'User ' || p_admin_id;
    SELECT role, is_active INTO v_role, v_active
    FROM   users
    WHERE  user_id = p_admin_id;

    IF v_active <> 'Y' THEN
      RAISE_APPLICATION_ERROR(-20004, 'User ' || p_admin_id || ' is not active');
    END IF;
    IF v_role <> c_role_admin THEN
      log_action(p_admin_id, 'FLAGS', p_flag_id, 'resolve_flag denied: role ' || v_role);
      RAISE_APPLICATION_ERROR(-20005, 'Only ADMIN users can resolve flags');
    END IF;

    v_missing := 'Flag ' || p_flag_id;
    SELECT * INTO v_flag
    FROM   flags
    WHERE  flag_id = p_flag_id
    FOR UPDATE;

    IF v_flag.status <> 'OPEN' THEN
      RAISE_APPLICATION_ERROR(-20008, 'Flag ' || p_flag_id || ' is already resolved');
    END IF;

    UPDATE flags
    SET    status      = 'RESOLVED',
           resolution  = v_resolution,
           resolved_by = p_admin_id,
           resolved_at = SYSTIMESTAMP
    WHERE  flag_id = p_flag_id;

    p_new_status := CASE v_resolution WHEN 'RETURNED' THEN c_pending ELSE c_archived END;
    set_clip_status(v_flag.clip_id, p_new_status);

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      ROLLBACK TO sp_resolve_flag;
      RAISE_APPLICATION_ERROR(-20012, v_missing || ' does not exist');
    WHEN OTHERS THEN
      ROLLBACK TO sp_resolve_flag;
      RAISE;
  END resolve_flag;

  PROCEDURE export_approved_dataset (
    p_max_rows       IN  PLS_INTEGER,
    p_rows_exported  OUT PLS_INTEGER
  ) IS
    CURSOR cur_approved IS
      SELECT file_name, verified_text
      FROM   vw_approved_dataset
      ORDER  BY clip_code;
    v_row cur_approved%ROWTYPE;
  BEGIN
    IF p_max_rows IS NULL OR p_max_rows < 1 THEN
      RAISE_APPLICATION_ERROR(-20009, 'Maximum rows must be 1 or more');
    END IF;

    p_rows_exported := 0;
    DBMS_OUTPUT.PUT_LINE('file_name|text');

    OPEN cur_approved;
    LOOP
      FETCH cur_approved INTO v_row;
      EXIT WHEN cur_approved%NOTFOUND OR p_rows_exported >= p_max_rows;
      DBMS_OUTPUT.PUT_LINE(v_row.file_name || '|' || v_row.verified_text);
      p_rows_exported := p_rows_exported + 1;
    END LOOP;
    CLOSE cur_approved;

  EXCEPTION
    WHEN OTHERS THEN
      IF cur_approved%ISOPEN THEN
        CLOSE cur_approved;
      END IF;
      RAISE;
  END export_approved_dataset;

END pkg_klarify;
/

SHOW ERRORS PACKAGE BODY pkg_klarify
