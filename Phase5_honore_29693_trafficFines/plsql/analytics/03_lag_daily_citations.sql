-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 03_lag_daily_citations.sql
-- Purpose    : Window functions LAG and LEAD.
-- Question   : How does the number of citations each day compare with the
--              day before and the day after?
-- Decision   : Spot sudden rises (operations, events) and plan patrols.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME
SELECT stop_date,
       citations,
       LAG(citations)  OVER (ORDER BY stop_date) AS previous_day,
       citations - LAG(citations) OVER (ORDER BY stop_date) AS change_vs_previous,
       LEAD(citations) OVER (ORDER BY stop_date) AS next_day
FROM  (SELECT s.stop_date, COUNT(*) AS citations
       FROM   stop s JOIN violation v ON v.stop_id = s.stop_id
       WHERE  v.violation_kind = 'CITATION'
       GROUP  BY s.stop_date)
ORDER  BY stop_date;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
