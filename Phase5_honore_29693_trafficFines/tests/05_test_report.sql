-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 05_test_report.sql
-- Purpose    : Report of all recorded tests: expected vs actual and
--              PASS/FAIL, plus proof that every object compiled (VALID).
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET LINESIZE 250
SET PAGESIZE 200
SHOW CON_NAME
COLUMN test_id FORMAT A5
COLUMN object_name FORMAT A36
COLUMN test_type FORMAT A7
COLUMN input_text FORMAT A38
COLUMN expected FORMAT A30
COLUMN actual FORMAT A45
SELECT test_id, object_name, test_type, input_text, expected, actual, result
FROM   test_result ORDER BY test_id;

SELECT result, COUNT(*) AS tests FROM test_result GROUP BY result;
SELECT test_type, COUNT(*) AS tests FROM test_result GROUP BY test_type ORDER BY 1;

-- Every PL/SQL object compiled without errors (all VALID, no rows in user_errors)
COLUMN object_name FORMAT A30
SELECT object_type, object_name, status
FROM   user_objects
WHERE  object_type IN ('FUNCTION','PROCEDURE','PACKAGE','PACKAGE BODY')
ORDER  BY object_type, object_name;
SELECT COUNT(*) AS compile_errors FROM user_errors;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
