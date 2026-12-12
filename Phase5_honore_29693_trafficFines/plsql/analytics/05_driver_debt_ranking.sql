-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 05_driver_debt_ranking.sql
-- Purpose    : Window functions SUM() OVER (PARTITION BY ...), FIRST_VALUE, ROW_NUMBER.
-- Question   : Which drivers owe the most, how many fines does each have,
--              and what is their oldest unpaid due date?
-- Decision   : Choose whom to contact first for recovery of unpaid fines.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME
SELECT *
FROM  (SELECT driver_id, fine_id, status_code, balance, due_date,
              COUNT(*)     OVER (PARTITION BY driver_id)                    AS open_fines,
              SUM(balance) OVER (PARTITION BY driver_id)                    AS driver_total_balance,
              FIRST_VALUE(due_date) OVER (PARTITION BY driver_id ORDER BY due_date) AS oldest_due_date,
              ROW_NUMBER() OVER (PARTITION BY driver_id ORDER BY balance DESC, fine_id) AS rn
       FROM   vw_fine_details
       WHERE  balance > 0)
WHERE  rn = 1
ORDER  BY driver_total_balance DESC, driver_id
FETCH FIRST 10 ROWS ONLY;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
