/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 04_archive_log.sql - archive log mode
*/

/*
  Archive logging cannot be enabled for a single PDB.
  All PDBs in a CDB share the same redo logs and control file,
  so the archive log mode applies to the whole CDB.
  It can only be changed by SYSDBA in CDB$ROOT, with a restart of the CDB.
*/

SET ECHO ON
SET VERIFY OFF
SET LINESIZE 200
SET PAGESIZE 100

DEFINE pdb_name = fri_d_20251sen202_yves_klfy_db

ALTER SESSION SET CONTAINER = CDB$ROOT;
SHOW CON_NAME

-- Current archive log mode
ARCHIVE LOG LIST
SELECT name, log_mode, TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS checked_at
FROM   v$database;

-- Enable ARCHIVELOG mode (local installation only, not the lab server)
PAUSE >>> LOCAL INSTALLATION ONLY. Press ENTER to enable ARCHIVELOG, or Ctrl+C to stop.

HOST mkdir -p /opt/oracle/oradata/XE/archivelog
ALTER SYSTEM SET log_archive_dest_1 = 'LOCATION=/opt/oracle/oradata/XE/archivelog' SCOPE = SPFILE;

SHUTDOWN IMMEDIATE
STARTUP MOUNT
ALTER DATABASE ARCHIVELOG;
ALTER DATABASE OPEN;

-- Confirm
ARCHIVE LOG LIST
SELECT name, log_mode FROM v$database;

COLUMN name      FORMAT A32
COLUMN open_mode FORMAT A12
SELECT name, open_mode FROM v$pdbs WHERE name = UPPER('&pdb_name');
