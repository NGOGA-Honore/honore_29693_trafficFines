-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : q03_subqueries.sql
-- Purpose    : Test queries with subqueries (IN, EXISTS, scalar, correlated).
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME
COLUMN make FORMAT A12
COLUMN model FORMAT A12
COLUMN description FORMAT A60

-- Q3.1 Vehicles stopped more than once (IN + GROUP BY subquery)
SELECT ve.vehicle_id, ve.make, ve.model, ve.model_year,
       (SELECT COUNT(*) FROM stop s WHERE s.vehicle_id = ve.vehicle_id) AS stops
FROM   vehicle ve
WHERE  ve.vehicle_id IN (SELECT vehicle_id FROM stop GROUP BY vehicle_id HAVING COUNT(*) > 1)
ORDER  BY stops DESC, ve.vehicle_id
FETCH FIRST 10 ROWS ONLY;

-- Q3.2 Charges never cited (NOT EXISTS)
SELECT COUNT(*) AS charges_never_cited
FROM   violation_type vt
WHERE  NOT EXISTS (SELECT 1 FROM violation v
                   WHERE v.charge_code = vt.charge_code AND v.violation_kind = 'CITATION');

-- Q3.3 Fines larger than the average fine (scalar subquery)
SELECT (SELECT COUNT(*) FROM fine WHERE amount > (SELECT AVG(amount) FROM fine)) AS fines_above_average,
       (SELECT ROUND(AVG(amount)) FROM fine) AS average_fine
FROM   dual;

-- Q3.4 Correlated: for each severity, the charge with the most citations
SELECT vt.severity, vt.charge_code, vt.description, x.citations
FROM   violation_type vt
JOIN  (SELECT charge_code, COUNT(*) AS citations FROM violation
       WHERE violation_kind = 'CITATION' GROUP BY charge_code) x
       ON x.charge_code = vt.charge_code
WHERE  x.citations = (SELECT MAX(COUNT(*)) FROM violation v2
                      JOIN violation_type t2 ON t2.charge_code = v2.charge_code
                      WHERE v2.violation_kind = 'CITATION' AND t2.severity = vt.severity
                      GROUP BY v2.charge_code)
ORDER  BY vt.severity;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
