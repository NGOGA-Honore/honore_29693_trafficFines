-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : q05_explain_plan.sql
-- Purpose    : Execution plan of one query before and after its index
--              (idx_stop_stop_date). The index is dropped and created again.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME

-- Query: all stops of one day (daily report)
-- BEFORE: without the index -> TABLE ACCESS FULL on STOP
DROP INDEX idx_stop_stop_date;
EXPLAIN PLAN SET STATEMENT_ID = 'before' FOR
  SELECT stop_id, stop_time, location_text FROM stop WHERE stop_date = DATE '2019-09-05';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'before', 'BASIC +ROWS +COST'));

-- AFTER: with the index -> INDEX RANGE SCAN on IDX_STOP_STOP_DATE
CREATE INDEX idx_stop_stop_date ON stop (stop_date) TABLESPACE traffic_idx;
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'STOP', cascade => TRUE)
EXPLAIN PLAN SET STATEMENT_ID = 'after' FOR
  SELECT stop_id, stop_time, location_text FROM stop WHERE stop_date = DATE '2019-09-05';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'after', 'BASIC +ROWS +COST'));

-- Second example: payments of one fine, with idx_payment_fine_id
EXPLAIN PLAN SET STATEMENT_ID = 'pay' FOR
  SELECT * FROM payment WHERE fine_id = 100;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'pay', 'BASIC +ROWS +COST'));

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
