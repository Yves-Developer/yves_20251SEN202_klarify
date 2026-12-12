/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 05_trg_clips_compound.sql - compound trigger on CLIPS
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- CLIPS is changed in bulk (FORALL, mass updates). One compound trigger:
--   BEFORE STATEMENT : checks the weekday/holiday rule once
--   AFTER EACH ROW   : counts rows and status changes (no query on CLIPS, so no ORA-04091)
--   AFTER STATEMENT  : blocks mass deletes and writes one audit row with the totals
CREATE OR REPLACE TRIGGER trg_clips_compound
FOR INSERT OR UPDATE OR DELETE ON clips
COMPOUND TRIGGER

  v_operation      dml_audit_log.operation%TYPE;
  v_rows           PLS_INTEGER;
  v_status_changes PLS_INTEGER;
  v_first_ids      VARCHAR2(100);

  BEFORE STATEMENT IS
  BEGIN
    v_operation      := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_rows           := 0;
    v_status_changes := 0;
    v_first_ids      := NULL;
    pkg_dml_audit.check_rule('CLIPS', v_operation, p_log_allowed => FALSE);
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
  BEGIN
    v_rows := v_rows + 1;
    IF UPDATING('STATUS') AND :OLD.status <> :NEW.status THEN
      v_status_changes := v_status_changes + 1;
    END IF;
    IF v_rows <= 5 THEN
      v_first_ids := v_first_ids || ' ' || NVL(:NEW.clip_id, :OLD.clip_id);
    END IF;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
  BEGIN
    IF DELETING AND v_rows > pkg_dml_audit.c_max_clip_deletes THEN
      pkg_dml_audit.deny('CLIPS', 'DELETE', v_rows, -20102,
        'DELETE on CLIPS is not allowed: ' || v_rows || ' clips in one statement (limit '
        || pkg_dml_audit.c_max_clip_deletes || '). Archive clips instead of deleting them.');
    END IF;
    pkg_dml_audit.log_allowed('CLIPS', v_operation, v_rows,
      'Allowed: ' || v_rows || ' row(s), ' || v_status_changes || ' status change(s); first clip ids:'
      || v_first_ids);
  END AFTER STATEMENT;

END trg_clips_compound;
/
SHOW ERRORS TRIGGER trg_clips_compound

SHOW CON_NAME
