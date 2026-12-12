-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : 03_indexes.sql
-- Purpose    : Index every foreign key column and the columns used
--              most in WHERE / JOIN / ORDER BY. All in TRAFFIC_IDX.
--              The execution plan before/after is in
--              queries/q06_explain_plan.sql (it needs loaded data).
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME

-- Foreign key columns (Oracle does not index them automatically)
-- VEHICLE.driver_id: join vehicle->driver, and lets a driver delete check children fast
CREATE INDEX idx_vehicle_driver_id    ON vehicle (driver_id)      TABLESPACE traffic_idx;
-- STOP.vehicle_id: "all stops of this vehicle" (repeat-offender check in Phase V)
CREATE INDEX idx_stop_vehicle_id      ON stop (vehicle_id)        TABLESPACE traffic_idx;
-- STOP.unit_id: needed by ON DELETE SET NULL so a unit delete does not scan STOP
CREATE INDEX idx_stop_unit_id         ON stop (unit_id)           TABLESPACE traffic_idx;
-- VIOLATION.stop_id is the leading column of uq_violation_stop_charge,
-- so that unique index already serves the CASCADE delete. No extra index.
-- VIOLATION.charge_code: join to the fine schedule, totals per charge
CREATE INDEX idx_violation_charge_code ON violation (charge_code) TABLESPACE traffic_idx;
-- FINE.violation_id is covered by uq_fine_violation_id. No extra index.
-- FINE.status_code + due_date (COMPOSITE): "overdue fines" = status and due date together;
-- its leading column also indexes the foreign key fk_fine_fine_status
CREATE INDEX idx_fine_status_due_date ON fine (status_code, due_date) TABLESPACE traffic_idx;
-- PAYMENT.fine_id: all payments of a fine (balance, audit, Phase V procedures)
CREATE INDEX idx_payment_fine_id      ON payment (fine_id)        TABLESPACE traffic_idx;
-- PAYMENT.channel_code: foreign key, totals per channel
CREATE INDEX idx_payment_channel_code ON payment (channel_code)   TABLESPACE traffic_idx;

-- Frequently searched columns
-- STOP.stop_date: daily reports and date ranges
CREATE INDEX idx_stop_stop_date       ON stop (stop_date)         TABLESPACE traffic_idx;
-- PAYMENT.payment_date: daily cash reports, running totals
CREATE INDEX idx_payment_payment_date ON payment (payment_date)   TABLESPACE traffic_idx;
-- FUNCTION-BASED: officers type the make in any case ("toyota", "Toyota")
CREATE INDEX idx_vehicle_upper_make   ON vehicle (UPPER(make))    TABLESPACE traffic_idx;
-- AUDIT_LOG: look-ups by table and time (Phase VI queries)
CREATE INDEX idx_audit_log_table_time ON audit_log (table_name, changed_at) TABLESPACE traffic_idx;

COLUMN index_name FORMAT A28
COLUMN table_name FORMAT A16
COLUMN uniqueness FORMAT A10
COLUMN tablespace_name FORMAT A12
COLUMN index_type FORMAT A22
SELECT index_name, table_name, uniqueness, index_type, tablespace_name
FROM   user_indexes
WHERE  table_name NOT LIKE 'STG%'
ORDER  BY table_name, index_name;

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
