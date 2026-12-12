-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VI   : trace/01_sql_trace.sql
-- Purpose    : SQL Trace of two transactions that do the same work
--              (insert 200 payments) in two different ways:
--                TXN_A: row by row, dynamic SQL with LITERAL values
--                       (a new SQL text each time -> a hard parse each time)
--                TXN_B: one FORALL bulk insert with BIND variables
--              Both are rolled back. Then format each trace with TKPROF:
--                tkprof <TXN_A trace file> trace\txn_a_tkprof.txt sys=no sort=exeela,fchela
--                tkprof <TXN_B trace file> trace\txn_b_tkprof.txt sys=no sort=exeela,fchela
--              The trace file names are printed at the end of this script.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SET LINESIZE 250
SET SERVEROUTPUT ON
SHOW CON_NAME

-- allowed business date (Saturday) so the weekday rule does not block the test
EXEC pkg_rule_clock.set_test_date(DATE '2026-12-12')
ALTER SESSION SET TIMED_STATISTICS = TRUE;
ALTER SESSION SET STATISTICS_LEVEL = ALL;

-- ===== TRANSACTION A =====
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'TXN_A_29693';
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE)
DECLARE
  v_count PLS_INTEGER := 0;
BEGIN
  FOR r IN (SELECT fine_id FROM fine WHERE status_code IN ('ISSUED','OVERDUE')
            AND amount_paid = 0 ORDER BY fine_id FETCH FIRST 200 ROWS ONLY) LOOP
    EXECUTE IMMEDIATE
      'INSERT INTO payment (fine_id, channel_code, amount, payment_date) VALUES (' ||
      r.fine_id || ', ''MOMO'', 1000, DATE ''2026-12-12'')';
    v_count := v_count + 1;
  END LOOP;
  DBMS_OUTPUT.PUT_LINE('TXN_A inserted ' || v_count || ' payments');
END;
/
ROLLBACK;
EXEC DBMS_SESSION.SESSION_TRACE_DISABLE
COLUMN trace_file FORMAT A150
SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';

-- ===== TRANSACTION B =====
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'TXN_B_29693';
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE)
DECLARE
  TYPE t_ids IS TABLE OF fine.fine_id%TYPE;
  v_ids t_ids;
BEGIN
  SELECT fine_id BULK COLLECT INTO v_ids
  FROM   fine WHERE status_code IN ('ISSUED','OVERDUE') AND amount_paid = 0
  ORDER  BY fine_id FETCH FIRST 200 ROWS ONLY;

  FORALL i IN 1 .. v_ids.COUNT
    INSERT INTO payment (fine_id, channel_code, amount, payment_date)
    VALUES (v_ids(i), 'MOMO', 1000, DATE '2026-12-12');
  DBMS_OUTPUT.PUT_LINE('TXN_B inserted ' || SQL%ROWCOUNT || ' payments');
END;
/
ROLLBACK;
EXEC DBMS_SESSION.SESSION_TRACE_DISABLE
SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';

EXEC pkg_rule_clock.clear_test_date

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
