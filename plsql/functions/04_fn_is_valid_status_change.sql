/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 04_fn_is_valid_status_change.sql - validation: allowed clip status changes
*/

SET ECHO ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Returns 'Y' if the workflow allows the change, otherwise 'N' (usable in SQL)
CREATE OR REPLACE FUNCTION fn_is_valid_status_change (
  p_from IN clips.status%TYPE,
  p_to   IN clips.status%TYPE
) RETURN VARCHAR2
DETERMINISTIC
IS
  v_allowed BOOLEAN;
BEGIN
  IF p_from IS NULL OR p_to IS NULL
     OR p_from NOT IN (pkg_klarify.c_pending, pkg_klarify.c_in_review, pkg_klarify.c_needs_rework,
                       pkg_klarify.c_flagged, pkg_klarify.c_approved, pkg_klarify.c_archived)
     OR p_to   NOT IN (pkg_klarify.c_pending, pkg_klarify.c_in_review, pkg_klarify.c_needs_rework,
                       pkg_klarify.c_flagged, pkg_klarify.c_approved, pkg_klarify.c_archived) THEN
    RAISE_APPLICATION_ERROR(-20009, 'Unknown clip status: ' || NVL(p_from, 'NULL') || ' -> ' || NVL(p_to, 'NULL'));
  END IF;

  v_allowed :=
       (p_from = pkg_klarify.c_pending      AND p_to IN (pkg_klarify.c_in_review, pkg_klarify.c_flagged))
    OR (p_from = pkg_klarify.c_in_review    AND p_to IN (pkg_klarify.c_approved, pkg_klarify.c_needs_rework,
                                                         pkg_klarify.c_in_review, pkg_klarify.c_flagged))
    OR (p_from = pkg_klarify.c_needs_rework AND p_to IN (pkg_klarify.c_in_review, pkg_klarify.c_flagged))
    OR (p_from = pkg_klarify.c_flagged      AND p_to IN (pkg_klarify.c_pending, pkg_klarify.c_archived));
  -- APPROVED and ARCHIVED are final: no change is allowed

  RETURN CASE WHEN v_allowed THEN 'Y' ELSE 'N' END;
END fn_is_valid_status_change;
/

SHOW ERRORS FUNCTION fn_is_valid_status_change
