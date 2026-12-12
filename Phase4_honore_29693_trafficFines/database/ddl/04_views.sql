-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : 04_views.sql
-- Purpose    : Five views: reporting (join), summary (GROUP BY),
--              daily summary, a WITH READ ONLY view and a
--              WITH CHECK OPTION view.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME

-- 1. REPORTING view: one readable row per fine, joining 7 tables
CREATE OR REPLACE VIEW vw_fine_details AS
SELECT f.fine_id,
       f.status_code,
       fs.status_name,
       s.source_seq_id,
       s.stop_date,
       s.stop_time,
       s.location_text,
       au.unit_name,
       v.charge_code,
       vt.description      AS charge_description,
       vt.severity,
       f.amount,
       f.surcharge_amount,
       f.amount + f.surcharge_amount                 AS total_due,
       f.amount_paid,
       f.amount + f.surcharge_amount - f.amount_paid AS balance,
       f.issue_date,
       f.due_date,
       ve.vehicle_id,
       ve.make,
       ve.model,
       ve.driver_id
FROM   fine f
JOIN   fine_status    fs ON fs.status_code  = f.status_code
JOIN   violation      v  ON v.violation_id  = f.violation_id
JOIN   violation_type vt ON vt.charge_code  = v.charge_code
JOIN   stop           s  ON s.stop_id       = v.stop_id
JOIN   vehicle        ve ON ve.vehicle_id   = s.vehicle_id
LEFT JOIN agency_unit au ON au.unit_id      = s.unit_id;

-- 2. SUMMARY view: fines and money per severity and status (GROUP BY)
CREATE OR REPLACE VIEW vw_fine_summary_by_severity AS
SELECT vt.severity,
       f.status_code,
       COUNT(*)                                  AS fines,
       SUM(f.amount + f.surcharge_amount)        AS total_due,
       SUM(f.amount_paid)                        AS total_paid,
       SUM(f.amount + f.surcharge_amount - f.amount_paid) AS total_outstanding
FROM   fine f
JOIN   violation v       ON v.violation_id = f.violation_id
JOIN   violation_type vt ON vt.charge_code = v.charge_code
GROUP  BY vt.severity, f.status_code;

-- 3. SUMMARY view: stops, violations and citations per day and unit
CREATE OR REPLACE VIEW vw_daily_unit_activity AS
SELECT s.stop_date,
       NVL(au.unit_name, '(no unit)')            AS unit_name,
       COUNT(DISTINCT s.stop_id)                 AS stops,
       COUNT(v.violation_id)                     AS violations,
       SUM(CASE WHEN v.violation_kind = 'CITATION' THEN 1 ELSE 0 END) AS citations
FROM   stop s
LEFT JOIN agency_unit au ON au.unit_id = s.unit_id
LEFT JOIN violation v    ON v.stop_id  = s.stop_id
GROUP  BY s.stop_date, NVL(au.unit_name, '(no unit)');

-- 4. PROTECTED view WITH READ ONLY: what a front-desk clerk may see
--    about unpaid fines. No DML is possible through it.
CREATE OR REPLACE VIEW vw_open_fines AS
SELECT fine_id, status_code, charge_code, severity, total_due,
       amount_paid, balance, due_date, driver_id
FROM   vw_fine_details
WHERE  status_code IN ('ISSUED','PARTPAID','OVERDUE')
WITH READ ONLY CONSTRAINT vw_open_fines_ro;

-- 5. PROTECTED view WITH CHECK OPTION: maintain only ACTIVE payment
--    channels; a row that would leave the view (is_active='N') is refused.
CREATE OR REPLACE VIEW vw_active_channels AS
SELECT channel_code, channel_name, is_active
FROM   payment_channel
WHERE  is_active = 'Y'
WITH CHECK OPTION CONSTRAINT vw_active_channels_chk;

COLUMN view_name FORMAT A30
SELECT view_name, read_only FROM user_views ORDER BY view_name;

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
