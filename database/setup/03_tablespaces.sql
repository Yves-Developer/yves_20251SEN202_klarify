/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 03_tablespaces.sql - tablespaces and user defaults
*/

SET ECHO ON
SET VERIFY OFF
SET LINESIZE 200
SET PAGESIZE 100

DEFINE pdb_name   = fri_d_20251sen202_yves_klfy_db
DEFINE admin_user = yves_admin
DEFINE admin_pw   = yves

CONNECT &admin_user/&admin_pw@//localhost:1521/&pdb_name
SHOW CON_NAME
SHOW USER

CREATE TABLESPACE klarify_data
  DATAFILE SIZE 100M
  AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

CREATE TABLESPACE klarify_idx
  DATAFILE SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

CREATE TEMPORARY TABLESPACE klarify_temp
  TEMPFILE SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

ALTER USER &admin_user
  DEFAULT TABLESPACE klarify_data
  TEMPORARY TABLESPACE klarify_temp
  QUOTA UNLIMITED ON klarify_data
  QUOTA UNLIMITED ON klarify_idx;

-- Confirm
COLUMN tablespace_name FORMAT A16
COLUMN contents        FORMAT A10
COLUMN status          FORMAT A8
SELECT tablespace_name, contents, status
FROM   dba_tablespaces
WHERE  tablespace_name LIKE 'KLARIFY%'
ORDER  BY tablespace_name;
