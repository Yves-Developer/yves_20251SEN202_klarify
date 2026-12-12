/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 01_pkg_klarify_spec.sql - package spec: constants, exceptions, public procedures
*/

SET ECHO ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

CREATE OR REPLACE PACKAGE pkg_klarify AS

  -- Business values kept in one place
  c_approvals_needed   CONSTANT PLS_INTEGER := 2;
  c_default_batch      CONSTANT PLS_INTEGER := 50;
  c_bulk_limit         CONSTANT PLS_INTEGER := 100;   -- rows fetched per BULK COLLECT

  c_pending            CONSTANT clips.status%TYPE := 'PENDING';
  c_in_review          CONSTANT clips.status%TYPE := 'IN_REVIEW';
  c_needs_rework       CONSTANT clips.status%TYPE := 'NEEDS_REWORK';
  c_flagged            CONSTANT clips.status%TYPE := 'FLAGGED';
  c_approved           CONSTANT clips.status%TYPE := 'APPROVED';
  c_archived           CONSTANT clips.status%TYPE := 'ARCHIVED';

  c_role_contributor   CONSTANT users.role%TYPE := 'CONTRIBUTOR';
  c_role_reviewer      CONSTANT users.role%TYPE := 'REVIEWER';
  c_role_admin         CONSTANT users.role%TYPE := 'ADMIN';

  -- Named exceptions (codes are listed in plsql/README.md)
  e_self_review        EXCEPTION;  PRAGMA EXCEPTION_INIT(e_self_review,        -20001);
  e_clip_locked        EXCEPTION;  PRAGMA EXCEPTION_INIT(e_clip_locked,        -20002);
  e_invalid_status     EXCEPTION;  PRAGMA EXCEPTION_INIT(e_invalid_status,     -20003);
  e_inactive_user      EXCEPTION;  PRAGMA EXCEPTION_INIT(e_inactive_user,      -20004);
  e_wrong_role         EXCEPTION;  PRAGMA EXCEPTION_INIT(e_wrong_role,         -20005);
  e_unknown_error_type EXCEPTION;  PRAGMA EXCEPTION_INIT(e_unknown_error_type, -20006);
  e_not_latest_version EXCEPTION;  PRAGMA EXCEPTION_INIT(e_not_latest_version, -20007);
  e_flag_not_open      EXCEPTION;  PRAGMA EXCEPTION_INIT(e_flag_not_open,      -20008);
  e_invalid_input      EXCEPTION;  PRAGMA EXCEPTION_INIT(e_invalid_input,      -20009);
  e_no_change          EXCEPTION;  PRAGMA EXCEPTION_INIT(e_no_change,          -20010);
  e_already_reviewed   EXCEPTION;  PRAGMA EXCEPTION_INIT(e_already_reviewed,   -20011);
  e_not_found          EXCEPTION;  PRAGMA EXCEPTION_INIT(e_not_found,          -20012);

  -- Admin closes a flag: RETURNED sends the clip back to PENDING, ARCHIVED archives it
  PROCEDURE resolve_flag (
    p_flag_id     IN  flags.flag_id%TYPE,
    p_admin_id    IN  users.user_id%TYPE,
    p_resolution  IN  flags.resolution%TYPE,
    p_new_status  OUT clips.status%TYPE
  );

  -- Prints the approved dataset as CSV lines (file name | verified text)
  PROCEDURE export_approved_dataset (
    p_max_rows       IN  PLS_INTEGER,
    p_rows_exported  OUT PLS_INTEGER
  );

END pkg_klarify;
/

SHOW ERRORS PACKAGE pkg_klarify
