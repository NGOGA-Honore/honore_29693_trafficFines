-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VI   : tests/02_security_tests.sql
-- Purpose    : Security tests: a user without privileges is blocked, the
--              clerk can only use the package, SQL injection attempts fail.
--              Connects as HONORE_CLERK, then back as HONORE_ADMIN.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
-- Passwords are typed when the script runs (not stored in GitHub)
SET VERIFY OFF
ACCEPT clerk_password CHAR PROMPT 'Password for honore_clerk: ' HIDE
ACCEPT admin_password CHAR PROMPT 'Password for honore_admin: ' HIDE
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON
WHENEVER SQLERROR CONTINUE

-- ===== A. SQL injection (as honore_admin) =====
-- A1. UNSAFE way (NOT used in the project, shown only to prove the risk):
--     input glued into the SQL text. The input closes the quote and adds
--     OR '1'='1', so the query counts ALL fines instead of none.
DECLARE
  v_input VARCHAR2(100) := 'NOSUCH'' OR ''1''=''1';
  v_sql   VARCHAR2(400);
  v_count NUMBER;
BEGIN
  v_sql := 'SELECT COUNT(*) FROM fine WHERE status_code = ''' || v_input || '''';
  DBMS_OUTPUT.PUT_LINE('Unsafe SQL built: ' || v_sql);
  EXECUTE IMMEDIATE v_sql INTO v_count;
  DBMS_OUTPUT.PUT_LINE('Unsafe result (injection worked): ' || v_count || ' fines');
END;
/
-- A2. SAFE function with a bind variable: same input -> error / 0 rows
SELECT fn_count_fines_by_status('NOSUCH'' OR ''1''=''1') AS safe_result FROM dual;
-- a short injection (10 characters) passes the length check but is only DATA for the bind: 0 rows
SELECT fn_count_fines_by_status(''' OR 1=1--') AS safe_result_short FROM dual;
SELECT fn_count_fines_by_status('PAID') AS paid_fines FROM dual;
-- A3. DBMS_ASSERT refuses a table name that carries extra SQL
SELECT fn_count_rows('FINE') AS fine_rows FROM dual;
SELECT fn_count_rows('fine WHERE 1=1 UNION SELECT COUNT(*) FROM dba_users') AS injected FROM dual;
SELECT fn_count_rows('dba_users') AS not_whitelisted FROM dual;

-- ===== B. Access control: connect as the clerk =====
CONNECT honore_clerk/&&clerk_password@//localhost:1521/wed_29693_honore_traffic_db
SET SERVEROUTPUT ON
SHOW USER
-- B1. direct table access is blocked (ORA-00942: the clerk cannot even see the table)
SELECT COUNT(*) FROM honore_admin.fine;
INSERT INTO honore_admin.payment (fine_id, channel_code, amount) VALUES (5, 'MOMO', 1000);
DELETE FROM honore_admin.audit_log;
-- B2. the clerk cannot change the business date to bypass the rule
EXEC honore_admin.pkg_rule_clock.set_test_date(DATE '2026-12-12')
-- B3. the clerk cannot create objects (no privilege)
CREATE TABLE my_table (x NUMBER);
-- B4. what the clerk IS allowed to do: read the protected view ...
SELECT COUNT(*) AS open_fines FROM honore_admin.vw_open_fines;
-- B5. ... and pay through the package. On a weekday the rule denies it and
--     the clerk gets a clear message; the attempt is logged with his name.
DECLARE
  v_pay NUMBER; v_bal NUMBER; v_status VARCHAR2(10); v_msg VARCHAR2(300);
BEGIN
  honore_admin.pkg_fine_service.pay_fine(5, 'MOMO', 1000, v_pay, v_bal, v_status, v_msg);
  DBMS_OUTPUT.PUT_LINE(v_status || ': ' || v_msg);
END;
/
-- B6. a user who does not exist / wrong password is refused
CONNECT hacker/hacker@//localhost:1521/wed_29693_honore_traffic_db

-- ===== back to the owner =====
CONNECT honore_admin/&&admin_password@//localhost:1521/wed_29693_honore_traffic_db
SET SERVEROUTPUT ON
SHOW USER
COLUMN db_user FORMAT A14
COLUMN message FORMAT A110
SELECT audit_id, TO_CHAR(changed_at, 'YYYY-MM-DD HH24:MI:SS') AS changed_at, db_user,
       table_name, operation, result, message
FROM   audit_log WHERE db_user = 'HONORE_CLERK' ORDER BY audit_id;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
