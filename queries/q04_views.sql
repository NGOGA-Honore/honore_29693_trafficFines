-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : q04_views.sql
-- Purpose    : Query each of the five views.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET LINESIZE 220
SET PAGESIZE 100
SHOW CON_NAME
COLUMN location_text FORMAT A28
COLUMN unit_name FORMAT A45
COLUMN charge_description FORMAT A40
COLUMN status_name FORMAT A12
COLUMN channel_name FORMAT A16

SELECT fine_id, status_name, stop_date, unit_name, charge_code, severity, total_due, amount_paid, balance
FROM   vw_fine_details ORDER BY fine_id FETCH FIRST 10 ROWS ONLY;

SELECT * FROM vw_fine_summary_by_severity ORDER BY severity, status_code;

SELECT * FROM vw_daily_unit_activity WHERE stop_date = DATE '2019-09-10' ORDER BY citations DESC;

SELECT status_code, COUNT(*) AS open_fines, SUM(balance) AS open_balance
FROM   vw_open_fines GROUP BY status_code;

SELECT * FROM vw_active_channels;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
