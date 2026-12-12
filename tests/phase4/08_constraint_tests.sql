-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : 08_constraint_tests.sql
-- Purpose    : Prove each constraint type works: every statement below
--              must be REJECTED with the Oracle error shown in the output.
--              The DEFAULT test is accepted and shows the default values.
--              Everything is rolled back at the end (no data changes).
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON
SHOW CON_NAME
WHENEVER SQLERROR CONTINUE

-- 1. PRIMARY KEY: a second status with code PAID -> ORA-00001 (pk_fine_status)
INSERT INTO fine_status (status_code, status_name) VALUES ('PAID', 'Paid again');

-- 2. FOREIGN KEY: a payment for a fine that does not exist -> ORA-02291 (fk_payment_fine)
INSERT INTO payment (fine_id, channel_code, amount) VALUES (999999, 'MOMO', 1000);

-- 3. NOT NULL: a stop without a date -> ORA-01400 (nn_stop_stop_date)
INSERT INTO stop (source_seq_id, vehicle_id, stop_date, stop_time)
VALUES ('test-not-null', 1, NULL, '10:00');

-- 4. UNIQUE: the same charge twice at the same stop -> ORA-00001 (uq_violation_stop_charge)
INSERT INTO violation (stop_id, charge_code, violation_kind)
SELECT stop_id, charge_code, 'WARNING' FROM violation WHERE ROWNUM = 1;

-- 5. UNIQUE: a second fine for the same violation -> ORA-00001 (uq_fine_violation_id)
INSERT INTO fine (violation_id, amount, issue_date, due_date)
SELECT violation_id, 10000, SYSDATE, SYSDATE + 30 FROM fine WHERE ROWNUM = 1;

-- 6. CHECK: a negative payment -> ORA-02290 (ck_payment_amount)
INSERT INTO payment (fine_id, channel_code, amount)
SELECT fine_id, 'MOMO', -500 FROM fine WHERE ROWNUM = 1;

-- 7. CHECK: an unknown severity -> ORA-02290 (ck_violation_type_severity)
UPDATE violation_type SET severity = 'EXTREME' WHERE ROWNUM = 1;

-- 8. CHECK: overpayment stored on a fine -> ORA-02290 (ck_fine_amount_paid)
UPDATE fine SET amount_paid = amount + surcharge_amount + 1 WHERE ROWNUM = 1;

-- 9. CHECK: due date before issue date -> ORA-02290 (ck_fine_due_date)
UPDATE fine SET due_date = issue_date - 1 WHERE ROWNUM = 1;

-- 10. CHECK: an impossible time 25:61 -> ORA-02290 (ck_stop_stop_time)
UPDATE stop SET stop_time = '25:61' WHERE ROWNUM = 1;

-- 11. CHECK OPTION view: deactivating a channel through vw_active_channels -> ORA-01402
UPDATE vw_active_channels SET is_active = 'N' WHERE channel_code = 'MOMO';

-- 12. READ ONLY view: no DML through vw_open_fines -> ORA-42399
DELETE FROM vw_open_fines WHERE ROWNUM = 1;

-- 13. DEFAULT: insert a driver without created_at, and a fine without
--     status / surcharge / amount_paid -> accepted, defaults filled in
INSERT INTO driver (driver_state, license_state) VALUES ('MD', 'MD');
SELECT driver_id, driver_state, TO_CHAR(created_at,'YYYY-MM-DD HH24:MI') AS created_at
FROM   driver WHERE driver_id = (SELECT MAX(driver_id) FROM driver);

ROLLBACK;

-- Status of every constraint (all must be ENABLED and VALIDATED)
COLUMN constraint_name FORMAT A32
COLUMN table_name FORMAT A18
COLUMN type FORMAT A4
SELECT constraint_name, constraint_type AS type, table_name, status, validated
FROM   user_constraints
WHERE  table_name NOT LIKE 'STG%' AND table_name NOT LIKE 'BIN$%'
ORDER  BY table_name, constraint_type, constraint_name;

SELECT status, validated, COUNT(*) AS constraints
FROM   user_constraints
WHERE  table_name NOT LIKE 'BIN$%'
GROUP  BY status, validated;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
