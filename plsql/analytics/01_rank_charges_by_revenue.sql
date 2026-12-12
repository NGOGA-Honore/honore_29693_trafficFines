-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 01_rank_charges_by_revenue.sql
-- Purpose    : Window function RANK / DENSE_RANK.
-- Question   : Inside each severity class, which charges bring the most
--              fine money, and what is their rank?
-- Decision   : Target the top-ranked offences with road-safety campaigns.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME
COLUMN description FORMAT A50
SELECT *
FROM  (SELECT vt.severity, vt.charge_code, SUBSTR(vt.description, 1, 50) AS description,
              COUNT(*)                     AS fines,
              SUM(f.amount)                AS fine_amount,
              RANK()       OVER (PARTITION BY vt.severity ORDER BY SUM(f.amount) DESC) AS rank_in_severity,
              DENSE_RANK() OVER (ORDER BY SUM(f.amount) DESC)                        AS overall_rank
       FROM   fine f
       JOIN   violation v       ON v.violation_id = f.violation_id
       JOIN   violation_type vt ON vt.charge_code = v.charge_code
       GROUP  BY vt.severity, vt.charge_code, vt.description)
WHERE  rank_in_severity <= 3
ORDER  BY severity, rank_in_severity;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
