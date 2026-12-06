/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 01_create_pdb.sql - create, open and save the PDB
*/

SET ECHO ON
SET VERIFY OFF
SET LINESIZE 200
SET PAGESIZE 100

DEFINE pdb_name = fri_d_20251sen202_yves_klfy_db
DEFINE admin_user = yves_admin
DEFINE admin_pw = yves

ALTER SESSION SET CONTAINER = CDB$ROOT;
SHOW CON_NAME

-- Create the PDB
CREATE PLUGGABLE DATABASE &pdb_name
  ADMIN USER &admin_user IDENTIFIED BY &admin_pw
  CREATE_FILE_DEST = '/opt/oracle/oradata';

-- Open the PDB and save its state
ALTER PLUGGABLE DATABASE &pdb_name OPEN;
ALTER PLUGGABLE DATABASE &pdb_name SAVE STATE;

-- Confirm
COLUMN name        FORMAT A32
COLUMN open_mode   FORMAT A12
COLUMN con_name    FORMAT A32
COLUMN state       FORMAT A10

SELECT con_id, name, open_mode, TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS checked_at
FROM   v$pdbs
WHERE  name = UPPER('&pdb_name');

SELECT con_name, state
FROM   dba_pdb_saved_states
WHERE  con_name = UPPER('&pdb_name');
