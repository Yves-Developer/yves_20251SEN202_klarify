/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 05_verify.sql - verify the setup
*/

SET ECHO OFF
SET VERIFY OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SET TRIMSPOOL ON

DEFINE pdb_name   = fri_d_20251sen202_yves_klfy_db
DEFINE admin_user = yves_admin

COLUMN run_at   FORMAT A20
COLUMN cdb_name FORMAT A10
COLUMN grantee  FORMAT A15

SPOOL 05_verify_output.txt

PROMPT ================================================================
PROMPT  Klarify - Phase III verification
PROMPT  MUGISHA Yves | 20251SEN202 | Group: Friday Group D
PROMPT ================================================================
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_at,
       SYS_CONTEXT('USERENV', 'DB_NAME') AS cdb_name
FROM   dual;

PROMPT
PROMPT [1] PDB exists and is open
COLUMN name       FORMAT A32
COLUMN open_mode  FORMAT A12
COLUMN restricted FORMAT A10
SELECT con_id, name, open_mode, restricted
FROM   v$pdbs
WHERE  name = UPPER('&pdb_name');

PROMPT Saved state (PDB reopens automatically after a restart)
COLUMN con_name FORMAT A32
COLUMN state    FORMAT A10
SELECT con_name, state
FROM   dba_pdb_saved_states
WHERE  con_name = UPPER('&pdb_name');

PROMPT
PROMPT [4] Archive log mode of the database (CDB-wide setting)
SELECT name, log_mode FROM v$database;

ALTER SESSION SET CONTAINER = &pdb_name;
SHOW CON_NAME

PROMPT
PROMPT [2] Admin user's default and temporary tablespaces
COLUMN username             FORMAT A15
COLUMN default_tablespace   FORMAT A18
COLUMN temporary_tablespace FORMAT A20
COLUMN account_status       FORMAT A15
SELECT username, default_tablespace, temporary_tablespace, account_status
FROM   dba_users
WHERE  username = UPPER('&admin_user');

PROMPT Roles granted to the admin user
COLUMN granted_role FORMAT A20
SELECT grantee, granted_role FROM dba_role_privs WHERE grantee = UPPER('&admin_user');

PROMPT Quotas (-1 = UNLIMITED)
COLUMN tablespace_name FORMAT A16
COLUMN quota           FORMAT A10
SELECT tablespace_name,
       CASE max_bytes WHEN -1 THEN 'UNLIMITED' ELSE TO_CHAR(max_bytes / 1024 / 1024) || 'M' END AS quota
FROM   dba_ts_quotas
WHERE  username = UPPER('&admin_user')
ORDER  BY tablespace_name;

PROMPT
PROMPT [3] Tablespaces: size, autoextend and maximum size
COLUMN type           FORMAT A9
COLUMN size_mb        FORMAT 99990
COLUMN autoextensible FORMAT A14
COLUMN next_mb        FORMAT 99990
COLUMN max_mb         FORMAT 99990
SELECT d.tablespace_name,
       'DATA' AS type,
       d.bytes / 1024 / 1024 AS size_mb,
       d.autoextensible,
       d.increment_by * t.block_size / 1024 / 1024 AS next_mb,
       d.maxbytes / 1024 / 1024 AS max_mb
FROM   dba_data_files d
JOIN   dba_tablespaces t ON t.tablespace_name = d.tablespace_name
WHERE  d.tablespace_name LIKE 'KLARIFY%'
UNION ALL
SELECT f.tablespace_name,
       'TEMP',
       f.bytes / 1024 / 1024,
       f.autoextensible,
       f.increment_by * t.block_size / 1024 / 1024,
       f.maxbytes / 1024 / 1024
FROM   dba_temp_files f
JOIN   dba_tablespaces t ON t.tablespace_name = f.tablespace_name
WHERE  f.tablespace_name LIKE 'KLARIFY%'
ORDER  BY 1;

PROMPT
PROMPT ================================ END =============================
SPOOL OFF
