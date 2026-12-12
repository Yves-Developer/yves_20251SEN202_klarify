/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 03_fn_approval_count.sql - calculation: approvals of a transcript version
*/

SET ECHO ON

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Number of different reviewers who approved the version
CREATE OR REPLACE FUNCTION fn_approval_count (
  p_version_id IN transcript_versions.version_id%TYPE
) RETURN PLS_INTEGER
IS
  v_version_id transcript_versions.version_id%TYPE;
  v_count      PLS_INTEGER;
BEGIN
  SELECT version_id INTO v_version_id
  FROM   transcript_versions
  WHERE  version_id = p_version_id;

  SELECT COUNT(DISTINCT reviewer_id) INTO v_count
  FROM   reviews
  WHERE  version_id = p_version_id
  AND    decision   = 'APPROVED';

  RETURN v_count;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20012, 'Version ' || p_version_id || ' does not exist');
END fn_approval_count;
/

SHOW ERRORS FUNCTION fn_approval_count
