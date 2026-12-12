-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : q01_joins.sql
-- Purpose    : Test queries with joins (inner, left outer, 6 tables).
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME
COLUMN unit_name FORMAT A45
COLUMN description FORMAT A55
COLUMN make FORMAT A12
COLUMN model FORMAT A12

-- Q1.1 Every overdue fine with its stop, unit, vehicle and charge (6-table join)
SELECT f.fine_id, s.stop_date, au.unit_name, ve.make, ve.model, vt.charge_code,
       f.amount + f.surcharge_amount - f.amount_paid AS balance
FROM   fine f
JOIN   violation v       ON v.violation_id = f.violation_id
JOIN   violation_type vt ON vt.charge_code = v.charge_code
JOIN   stop s            ON s.stop_id      = v.stop_id
JOIN   vehicle ve        ON ve.vehicle_id  = s.vehicle_id
LEFT JOIN agency_unit au ON au.unit_id     = s.unit_id
WHERE  f.status_code = 'OVERDUE'
ORDER  BY balance DESC, f.fine_id
FETCH FIRST 15 ROWS ONLY;

-- Q1.2 LEFT JOIN: payment channels and how many payments each received
--      (CASH has none and still appears)
SELECT pc.channel_code, pc.channel_name, pc.is_active, COUNT(p.payment_id) AS payments
FROM   payment_channel pc
LEFT JOIN payment p ON p.channel_code = pc.channel_code
GROUP  BY pc.channel_code, pc.channel_name, pc.is_active
ORDER  BY payments DESC;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
