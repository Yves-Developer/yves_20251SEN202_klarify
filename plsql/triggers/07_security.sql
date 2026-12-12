/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 07_security.sql - roles, lab users and privileges
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Least privilege: employees never get INSERT, UPDATE or DELETE on the tables.
-- They change data only through procedures, which check the business rules,
-- and the triggers still apply the weekday/holiday rule to every change.
BEGIN
  FOR u IN (SELECT username FROM all_users
            WHERE  username IN ('YVES_CONTRIB', 'YVES_REVIEWER', 'YVES_READER')) LOOP
    EXECUTE IMMEDIATE 'DROP USER ' || u.username || ' CASCADE';
  END LOOP;
  FOR r IN (SELECT role FROM dba_roles
            WHERE  role IN ('KLARIFY_CONTRIBUTOR', 'KLARIFY_REVIEWER', 'KLARIFY_READER')) LOOP
    EXECUTE IMMEDIATE 'DROP ROLE ' || r.role;
  END LOOP;
END;
/

CREATE ROLE klarify_reader;
CREATE ROLE klarify_contributor;
CREATE ROLE klarify_reviewer;

-- Reader: the verified dataset only
GRANT SELECT ON vw_approved_dataset TO klarify_reader;

-- Contributor: read clips, search, correct and flag
GRANT SELECT  ON vw_clip_details       TO klarify_contributor;
GRANT EXECUTE ON prc_search_clips      TO klarify_contributor;
GRANT EXECUTE ON prc_submit_correction TO klarify_contributor;
GRANT EXECUTE ON prc_flag_clip         TO klarify_contributor;

-- Reviewer: read clips, search, review and flag
GRANT SELECT  ON vw_clip_details       TO klarify_reviewer;
GRANT EXECUTE ON prc_search_clips      TO klarify_reviewer;
GRANT EXECUTE ON prc_review_version    TO klarify_reviewer;
GRANT EXECUTE ON prc_flag_clip         TO klarify_reviewer;

-- Lab users (password = first name, lab convention only)
-- The lab password is typed when the script runs; it is never stored in the repository
ACCEPT lab_pw CHAR PROMPT 'Password for the lab users: ' HIDE
SET ECHO OFF
SET VERIFY OFF
CREATE USER yves_reader   IDENTIFIED BY "&&lab_pw";
CREATE USER yves_contrib  IDENTIFIED BY "&&lab_pw";
CREATE USER yves_reviewer IDENTIFIED BY "&&lab_pw";
SET VERIFY ON
SET ECHO ON

GRANT CREATE SESSION, klarify_reader      TO yves_reader;
GRANT CREATE SESSION, klarify_contributor TO yves_contrib;
GRANT CREATE SESSION, klarify_reviewer    TO yves_reviewer;

-- Confirm
COLUMN grantee    FORMAT A20
COLUMN privilege  FORMAT A10
COLUMN table_name FORMAT A24
SELECT grantee, privilege, table_name
FROM   user_tab_privs_made
WHERE  grantee LIKE 'KLARIFY%'
ORDER  BY grantee, table_name;

COLUMN granted_role FORMAT A22
SELECT grantee, granted_role
FROM   dba_role_privs
WHERE  grantee IN ('YVES_READER', 'YVES_CONTRIB', 'YVES_REVIEWER')
ORDER  BY grantee;

SHOW CON_NAME
