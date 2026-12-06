/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 02_create_user.sql - PDB admin user and EM Express port
*/

SET ECHO ON
SET VERIFY OFF
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON

DEFINE pdb_name   = fri_d_20251sen202_yves_klfy_db
DEFINE admin_user = yves_admin
DEFINE admin_pw   = yves
DEFINE em_port    = 5502

-- Let EM Express log PDB users into their own PDB
EXEC DBMS_XDB_CONFIG.SETGLOBALPORTENABLED(TRUE)

ALTER SESSION SET CONTAINER = &pdb_name;
SHOW CON_NAME

-- Admin user (created in 01; created here only if missing)
DECLARE
  v_count NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_count FROM dba_users WHERE username = UPPER('&admin_user');
  IF v_count = 0 THEN
    EXECUTE IMMEDIATE 'CREATE USER &admin_user IDENTIFIED BY &admin_pw';
  ELSE
    EXECUTE IMMEDIATE 'ALTER USER &admin_user IDENTIFIED BY &admin_pw ACCOUNT UNLOCK';
  END IF;
END;
/

GRANT CREATE SESSION TO &admin_user;
GRANT DBA TO &admin_user;

-- EM Express HTTPS port
BEGIN
  DBMS_XDB_CONFIG.SETHTTPSPORT(&em_port);
  DBMS_OUTPUT.PUT_LINE('EM Express HTTPS port set to &em_port');
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('Could not set EM Express port: ' || SQLERRM);
END;
/

SELECT DBMS_XDB_CONFIG.GETHTTPSPORT AS em_https_port FROM dual;

COLUMN grantee      FORMAT A20
COLUMN granted_role FORMAT A20
SELECT grantee, granted_role FROM dba_role_privs WHERE grantee = UPPER('&admin_user');

-- Connect as the admin user
CONNECT &admin_user/&admin_pw@//localhost:1521/&pdb_name

SHOW CON_NAME
SHOW USER
COLUMN pdb_name       FORMAT A32
COLUMN connected_user FORMAT A15
COLUMN connected_at   FORMAT A20
SELECT SYS_CONTEXT('USERENV', 'CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV', 'SESSION_USER') AS connected_user,
       TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS connected_at
FROM   dual;
