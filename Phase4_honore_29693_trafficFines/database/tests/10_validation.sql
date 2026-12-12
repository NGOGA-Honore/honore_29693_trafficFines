-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : 10_validation.sql
-- Purpose    : Validate the load: row counts staging vs tables,
--              no orphans, constraints enabled and validated, and test
--              queries with joins, GROUP BY and subqueries.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME

-- 1. Row counts: raw -> clean -> tables
SELECT (SELECT COUNT(*) FROM stg_traffic_raw)                    AS raw_rows,
       (SELECT COUNT(*) FROM stg_traffic_clean)                  AS clean_rows,
       (SELECT COUNT(*) FROM violation)                          AS violation_rows,
       (SELECT COUNT(DISTINCT seqid) FROM stg_traffic_clean)     AS distinct_stops,
       (SELECT COUNT(*) FROM stop)                               AS stop_rows,
       (SELECT COUNT(DISTINCT charge_code) FROM stg_traffic_clean) AS distinct_charges,
       (SELECT COUNT(*) FROM violation_type)                     AS violation_type_rows,
       (SELECT COUNT(*) FROM stg_traffic_clean WHERE violation_kind = 'CITATION') AS citations,
       (SELECT COUNT(*) FROM fine)                               AS fine_rows
FROM dual;
-- raw - clean = duplicate tickets removed in 06_clean.sql (step 10)
SELECT step_no, rows_changed FROM stg_clean_log WHERE step_no = 10;

-- 2. Orphans: every child must find its parent (all expected 0)
SELECT 'vehicle without driver'      AS check_name, COUNT(*) AS orphans FROM vehicle v   WHERE NOT EXISTS (SELECT 1 FROM driver d    WHERE d.driver_id = v.driver_id) UNION ALL
SELECT 'stop without vehicle',          COUNT(*) FROM stop s      WHERE NOT EXISTS (SELECT 1 FROM vehicle v WHERE v.vehicle_id = s.vehicle_id) UNION ALL
SELECT 'stop with unknown unit',        COUNT(*) FROM stop s      WHERE s.unit_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM agency_unit a WHERE a.unit_id = s.unit_id) UNION ALL
SELECT 'violation without stop',        COUNT(*) FROM violation v WHERE NOT EXISTS (SELECT 1 FROM stop s WHERE s.stop_id = v.stop_id) UNION ALL
SELECT 'violation without charge',      COUNT(*) FROM violation v WHERE NOT EXISTS (SELECT 1 FROM violation_type t WHERE t.charge_code = v.charge_code) UNION ALL
SELECT 'fine without violation',        COUNT(*) FROM fine f      WHERE NOT EXISTS (SELECT 1 FROM violation v WHERE v.violation_id = f.violation_id) UNION ALL
SELECT 'payment without fine',          COUNT(*) FROM payment p   WHERE NOT EXISTS (SELECT 1 FROM fine f WHERE f.fine_id = p.fine_id) UNION ALL
SELECT 'fine total <> sum of payments', COUNT(*) FROM fine f      WHERE f.amount_paid <> (SELECT NVL(SUM(amount),0) FROM payment p WHERE p.fine_id = f.fine_id);

-- 3. Constraints: all ENABLED and VALIDATED, none with a SYS_C name
SELECT status, validated, COUNT(*) AS constraints
FROM   user_constraints WHERE table_name NOT LIKE 'BIN$%'
GROUP  BY status, validated;
SELECT COUNT(*) AS sys_c_names FROM user_constraints WHERE constraint_name LIKE 'SYS_C%';

-- 4. JOIN: the 10 most recent citations with vehicle and unit
COLUMN location_text FORMAT A30
COLUMN unit_name FORMAT A28
COLUMN make FORMAT A10
SELECT s.stop_date, s.stop_time, s.location_text, au.unit_name, ve.make, v.charge_code
FROM   violation v
JOIN   stop s       ON s.stop_id     = v.stop_id
JOIN   vehicle ve   ON ve.vehicle_id = s.vehicle_id
LEFT JOIN agency_unit au ON au.unit_id = s.unit_id
WHERE  v.violation_kind = 'CITATION'
ORDER  BY s.stop_date DESC, s.stop_time DESC
FETCH FIRST 10 ROWS ONLY;

-- 5. GROUP BY: violations per outcome
SELECT violation_kind, COUNT(*) AS violations FROM violation GROUP BY violation_kind ORDER BY 2 DESC;

-- 6. SUBQUERY: charges cited more often than the average charge
COLUMN description FORMAT A60
SELECT vt.charge_code, vt.description, COUNT(*) AS citations
FROM   violation v JOIN violation_type vt ON vt.charge_code = v.charge_code
WHERE  v.violation_kind = 'CITATION'
GROUP  BY vt.charge_code, vt.description
HAVING COUNT(*) > (SELECT AVG(cnt) FROM (SELECT COUNT(*) AS cnt FROM violation
                                         WHERE violation_kind = 'CITATION'
                                         GROUP BY charge_code))
ORDER  BY citations DESC
FETCH FIRST 10 ROWS ONLY;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
