/*
  Name       : MUGISHA Yves
  Student ID : 20251SEN202
  Group      : Friday Group D
  Project    : Klarify
  Script     : 05_execution_plan.sql - execution plan before and after an index
*/

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

CONNECT yves_admin/&&admin_pw@//localhost:1521/fri_d_20251sen202_yves_klfy_db
SHOW CON_NAME
SHOW USER

-- Query: the rework queue (clips sent back to contributors)
-- Before: the index is hidden from the optimizer
ALTER INDEX idx_clips_status_session_id INVISIBLE;

EXPLAIN PLAN SET STATEMENT_ID = 'before' FOR
SELECT clip_id, clip_code FROM clips WHERE status = 'NEEDS_REWORK';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'before', 'BASIC +ROWS +COST'));

-- After: the composite index is used
ALTER INDEX idx_clips_status_session_id VISIBLE;

EXPLAIN PLAN SET STATEMENT_ID = 'after' FOR
SELECT clip_id, clip_code FROM clips WHERE status = 'NEEDS_REWORK';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'after', 'BASIC +ROWS +COST'));

SHOW CON_NAME
SHOW USER
