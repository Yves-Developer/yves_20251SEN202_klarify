/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 10_prc_assign_pending_clips.sql - assign pending clips in bulk
*/

SET ECHO ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Gives a contributor a batch of unassigned pending clips.
-- Explicit cursor + BULK COLLECT ... LIMIT + FORALL: one SQL call per batch, not per row.
-- p_batch_size is IN OUT: the requested number goes in, the number assigned comes out.
CREATE OR REPLACE PROCEDURE prc_assign_pending_clips (
  p_contributor_id IN     users.user_id%TYPE,
  p_batch_size     IN OUT PLS_INTEGER
) IS
  CURSOR cur_pending_clips IS
    SELECT clip_id
    FROM   clips
    WHERE  status = pkg_klarify.c_pending
    AND    assigned_to IS NULL
    ORDER  BY clip_id
    FOR UPDATE SKIP LOCKED;

  TYPE t_clip_ids IS TABLE OF clips.clip_id%TYPE;
  v_clip_ids  t_clip_ids;
  v_role      users.role%TYPE;
  v_active    users.is_active%TYPE;
  v_requested PLS_INTEGER := NVL(p_batch_size, pkg_klarify.c_default_batch);
  v_assigned  PLS_INTEGER := 0;
BEGIN
  SAVEPOINT sp_assign_pending_clips;

  IF v_requested < 0 THEN
    RAISE_APPLICATION_ERROR(-20009, 'Batch size cannot be negative');
  END IF;

  SELECT role, is_active INTO v_role, v_active
  FROM   users
  WHERE  user_id = p_contributor_id;

  IF v_active <> 'Y' THEN
    RAISE_APPLICATION_ERROR(-20004, 'User ' || p_contributor_id || ' is not active');
  END IF;
  IF v_role <> pkg_klarify.c_role_contributor THEN
    RAISE_APPLICATION_ERROR(-20005, 'Only CONTRIBUTOR users can receive clips');
  END IF;

  IF v_requested > 0 THEN
    OPEN cur_pending_clips;
    LOOP
      FETCH cur_pending_clips BULK COLLECT INTO v_clip_ids
        LIMIT LEAST(pkg_klarify.c_bulk_limit, v_requested - v_assigned);
      EXIT WHEN v_clip_ids.COUNT = 0;

      FORALL i IN 1 .. v_clip_ids.COUNT
        UPDATE clips
        SET    assigned_to = p_contributor_id
        WHERE  clip_id = v_clip_ids(i);

      v_assigned := v_assigned + SQL%ROWCOUNT;
      EXIT WHEN v_assigned >= v_requested;
    END LOOP;
    CLOSE cur_pending_clips;
  END IF;

  p_batch_size := v_assigned;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_assign_pending_clips;
    RAISE_APPLICATION_ERROR(-20012, 'User ' || p_contributor_id || ' does not exist');
  WHEN OTHERS THEN
    IF cur_pending_clips%ISOPEN THEN
      CLOSE cur_pending_clips;
    END IF;
    ROLLBACK TO sp_assign_pending_clips;
    RAISE;
END prc_assign_pending_clips;
/

SHOW ERRORS PROCEDURE prc_assign_pending_clips
