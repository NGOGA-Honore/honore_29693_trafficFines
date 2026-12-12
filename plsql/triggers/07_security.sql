-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VI   : 07_security.sql
-- Purpose    : Security approach: least privilege and safe dynamic SQL.
--              * role TRAFFIC_CLERK_ROLE: may only READ two views and
--                EXECUTE pkg_fine_service (no direct INSERT/UPDATE/DELETE,
--                no pkg_rule_clock, so a clerk cannot fake the date).
--              * user HONORE_CLERK (lab password) gets only that role.
--              * fn_count_fines_by_status / fn_count_rows: dynamic SQL with
--                BIND VARIABLES and DBMS_ASSERT against SQL injection.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME

-- Safe dynamic SQL 1: the user value is passed as a BIND variable, never
-- glued into the SQL text, so a quote in the input cannot change the SQL.
CREATE OR REPLACE FUNCTION fn_count_fines_by_status (
  p_status IN VARCHAR2
) RETURN NUMBER
IS
  v_count NUMBER;
BEGIN
  IF p_status IS NULL OR LENGTH(p_status) > 10 THEN
    RAISE_APPLICATION_ERROR(-20015, 'Invalid status value.');
  END IF;
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM fine WHERE status_code = :st'
    INTO v_count USING UPPER(p_status);
  RETURN v_count;
END fn_count_fines_by_status;
/
SHOW ERRORS FUNCTION fn_count_fines_by_status

-- Safe dynamic SQL 2: a TABLE NAME cannot be a bind variable, so it is
-- checked with DBMS_ASSERT (must be an existing simple name) and with a
-- whitelist of the project tables.
CREATE OR REPLACE FUNCTION fn_count_rows (
  p_table_name IN VARCHAR2
) RETURN NUMBER
IS
  v_table VARCHAR2(130);
  v_count NUMBER;
BEGIN
  v_table := DBMS_ASSERT.SIMPLE_SQL_NAME(p_table_name);
  IF UPPER(v_table) NOT IN ('FINE','PAYMENT','STOP','VIOLATION','DRIVER','VEHICLE',
                            'VIOLATION_TYPE','AGENCY_UNIT','HOLIDAYS','AUDIT_LOG') THEN
    RAISE_APPLICATION_ERROR(-20016, 'Table ' || v_table || ' is not allowed.');
  END IF;
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || DBMS_ASSERT.ENQUOTE_NAME(UPPER(v_table))
    INTO v_count;
  RETURN v_count;
EXCEPTION
  WHEN DBMS_ASSERT.INVALID_SQL_NAME THEN   -- ORA-44003
    RAISE_APPLICATION_ERROR(-20017, 'Rejected: "' || SUBSTR(p_table_name, 1, 60) ||
                                    '" is not a valid table name.');
END fn_count_rows;
/
SHOW ERRORS FUNCTION fn_count_rows

-- Role and user (re-runnable)
BEGIN EXECUTE IMMEDIATE 'DROP USER honore_clerk CASCADE';
EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -1918 THEN RAISE; END IF; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP ROLE traffic_clerk_role';
EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -1919 THEN RAISE; END IF; END;
/
CREATE ROLE traffic_clerk_role;
GRANT SELECT  ON vw_open_fines             TO traffic_clerk_role;
GRANT SELECT  ON vw_fine_details           TO traffic_clerk_role;
GRANT EXECUTE ON pkg_fine_service          TO traffic_clerk_role;
GRANT EXECUTE ON fn_count_fines_by_status  TO traffic_clerk_role;

-- The clerk password is typed when the script runs; it is not stored in GitHub.
SET VERIFY OFF
ACCEPT clerk_password CHAR PROMPT 'Password for honore_clerk: ' HIDE
CREATE USER honore_clerk IDENTIFIED BY "&&clerk_password"
  DEFAULT TABLESPACE traffic_data QUOTA 0 ON traffic_data;
GRANT CREATE SESSION      TO honore_clerk;
GRANT traffic_clerk_role  TO honore_clerk;

COLUMN grantee FORMAT A20
COLUMN table_name FORMAT A26
COLUMN privilege FORMAT A10
SELECT grantee, table_name, privilege FROM user_tab_privs_made
WHERE  grantee = 'TRAFFIC_CLERK_ROLE' ORDER BY table_name;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
