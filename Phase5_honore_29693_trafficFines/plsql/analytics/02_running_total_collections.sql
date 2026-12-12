-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 02_running_total_collections.sql
-- Purpose    : Window function SUM() OVER (ORDER BY ...) running total.
-- Question   : How much money has been collected day after day, and what
--              share of all money due is collected so far?
-- Decision   : See if collection is on track and when reminders are needed.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME
SELECT payment_date,
       payments,
       collected,
       SUM(collected) OVER (ORDER BY payment_date
                            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total,
       ROUND(100 * SUM(collected) OVER (ORDER BY payment_date)
             / (SELECT SUM(amount + surcharge_amount) FROM fine), 1)       AS pct_of_total_due
FROM  (SELECT TRUNC(payment_date) AS payment_date, COUNT(*) AS payments, SUM(amount) AS collected
       FROM   payment
       GROUP  BY TRUNC(payment_date))
ORDER  BY payment_date;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
