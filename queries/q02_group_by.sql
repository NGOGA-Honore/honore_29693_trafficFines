-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : q02_group_by.sql
-- Purpose    : Test queries with GROUP BY and HAVING.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME
COLUMN unit_name FORMAT A45

-- Q2.1 Stops, violations and citations per unit
SELECT NVL(au.unit_name,'(no unit)') AS unit_name,
       COUNT(DISTINCT s.stop_id) AS stops,
       COUNT(v.violation_id)     AS violations,
       SUM(CASE WHEN v.violation_kind = 'CITATION' THEN 1 ELSE 0 END) AS citations
FROM   stop s
LEFT JOIN agency_unit au ON au.unit_id = s.unit_id
JOIN   violation v ON v.stop_id = s.stop_id
GROUP  BY NVL(au.unit_name,'(no unit)')
ORDER  BY citations DESC;

-- Q2.2 Money per fine status (designed amounts, RWF)
SELECT status_code, COUNT(*) AS fines,
       SUM(amount + surcharge_amount) AS total_due,
       SUM(amount_paid) AS total_paid
FROM   fine GROUP BY status_code ORDER BY status_code;

-- Q2.3 Days with more than 300 violations
SELECT s.stop_date, COUNT(*) AS violations
FROM   stop s JOIN violation v ON v.stop_id = s.stop_id
GROUP  BY s.stop_date HAVING COUNT(*) > 300
ORDER  BY s.stop_date;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
