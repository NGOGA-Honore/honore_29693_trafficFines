-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : 02_constraints.sql
-- Purpose    : Add FOREIGN KEY, UNIQUE and CHECK constraints, all named.
--              Delete rules: CASCADE on fk_violation_stop,
--              SET NULL on fk_stop_agency_unit, NO ACTION on the rest.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME

-- ---------- UNIQUE ----------
ALTER TABLE agency_unit ADD CONSTRAINT uq_agency_unit_agency_unit
  UNIQUE (agency_name, unit_name) USING INDEX TABLESPACE traffic_idx;
ALTER TABLE fine_status ADD CONSTRAINT uq_fine_status_status_name
  UNIQUE (status_name) USING INDEX TABLESPACE traffic_idx;
ALTER TABLE payment_channel ADD CONSTRAINT uq_payment_channel_channel_name
  UNIQUE (channel_name) USING INDEX TABLESPACE traffic_idx;
ALTER TABLE stop ADD CONSTRAINT uq_stop_source_seq_id
  UNIQUE (source_seq_id) USING INDEX TABLESPACE traffic_idx;
-- Duplicate-ticket rule: one charge only once per stop
ALTER TABLE violation ADD CONSTRAINT uq_violation_stop_charge
  UNIQUE (stop_id, charge_code) USING INDEX TABLESPACE traffic_idx;
-- At most one fine per violation
ALTER TABLE fine ADD CONSTRAINT uq_fine_violation_id
  UNIQUE (violation_id) USING INDEX TABLESPACE traffic_idx;
ALTER TABLE payment ADD CONSTRAINT uq_payment_reference_no
  UNIQUE (reference_no) USING INDEX TABLESPACE traffic_idx;

-- ---------- CHECK ----------
ALTER TABLE driver ADD CONSTRAINT ck_driver_driver_state
  CHECK (driver_state IS NULL OR REGEXP_LIKE(driver_state, '^[A-Z]{2}$'));
ALTER TABLE driver ADD CONSTRAINT ck_driver_license_state
  CHECK (license_state IS NULL OR REGEXP_LIKE(license_state, '^[A-Z]{2}$'));
ALTER TABLE vehicle ADD CONSTRAINT ck_vehicle_model_year
  CHECK (model_year IS NULL OR model_year BETWEEN 1950 AND 2027);
ALTER TABLE violation_type ADD CONSTRAINT ck_violation_type_severity
  CHECK (severity IN ('MINOR','MODERATE','SERIOUS'));
ALTER TABLE violation_type ADD CONSTRAINT ck_violation_type_base_fine
  CHECK (base_fine > 0);
ALTER TABLE fine_status ADD CONSTRAINT ck_fine_status_is_closed
  CHECK (is_closed IN ('Y','N'));
ALTER TABLE payment_channel ADD CONSTRAINT ck_payment_channel_is_active
  CHECK (is_active IN ('Y','N'));
ALTER TABLE stop ADD CONSTRAINT ck_stop_stop_time
  CHECK (REGEXP_LIKE(stop_time, '^([01][0-9]|2[0-3]):[0-5][0-9]$'));
ALTER TABLE stop ADD CONSTRAINT ck_stop_latitude
  CHECK (latitude IS NULL OR latitude BETWEEN -90 AND 90);
ALTER TABLE stop ADD CONSTRAINT ck_stop_longitude
  CHECK (longitude IS NULL OR longitude BETWEEN -180 AND 180);
ALTER TABLE stop ADD CONSTRAINT ck_stop_accident_flag
  CHECK (accident_flag IN ('Y','N'));
ALTER TABLE stop ADD CONSTRAINT ck_stop_fatal_flag
  CHECK (fatal_flag IN ('Y','N'));
ALTER TABLE violation ADD CONSTRAINT ck_violation_violation_kind
  CHECK (violation_kind IN ('WARNING','CITATION','ESERO','SERO'));
ALTER TABLE violation ADD CONSTRAINT ck_violation_contributed_flag
  CHECK (contributed_flag IN ('Y','N'));
ALTER TABLE fine ADD CONSTRAINT ck_fine_amount
  CHECK (amount > 0);
ALTER TABLE fine ADD CONSTRAINT ck_fine_surcharge_amount
  CHECK (surcharge_amount >= 0);
-- Overpayment can never be stored
ALTER TABLE fine ADD CONSTRAINT ck_fine_amount_paid
  CHECK (amount_paid >= 0 AND amount_paid <= amount + surcharge_amount);
ALTER TABLE fine ADD CONSTRAINT ck_fine_due_date
  CHECK (due_date >= issue_date);
ALTER TABLE payment ADD CONSTRAINT ck_payment_amount
  CHECK (amount > 0);
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_operation
  CHECK (operation IN ('INSERT','UPDATE','DELETE'));
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_result
  CHECK (result IN ('ALLOWED','DENIED'));

-- ---------- FOREIGN KEY ----------
-- NO ACTION (Oracle default, no clause): a driver with vehicles cannot be deleted
ALTER TABLE vehicle ADD CONSTRAINT fk_vehicle_driver
  FOREIGN KEY (driver_id) REFERENCES driver (driver_id);
-- NO ACTION: stops are evidence and must keep their vehicle
ALTER TABLE stop ADD CONSTRAINT fk_stop_vehicle
  FOREIGN KEY (vehicle_id) REFERENCES vehicle (vehicle_id);
-- SET NULL: if a unit is closed, its stops stay on record without a unit
ALTER TABLE stop ADD CONSTRAINT fk_stop_agency_unit
  FOREIGN KEY (unit_id) REFERENCES agency_unit (unit_id) ON DELETE SET NULL;
-- CASCADE: a violation cannot exist without its stop
ALTER TABLE violation ADD CONSTRAINT fk_violation_stop
  FOREIGN KEY (stop_id) REFERENCES stop (stop_id) ON DELETE CASCADE;
-- NO ACTION: a charge in use cannot leave the fine schedule
ALTER TABLE violation ADD CONSTRAINT fk_violation_violation_type
  FOREIGN KEY (charge_code) REFERENCES violation_type (charge_code);
-- NO ACTION: a fined violation cannot be deleted (protects the money trail)
ALTER TABLE fine ADD CONSTRAINT fk_fine_violation
  FOREIGN KEY (violation_id) REFERENCES violation (violation_id);
ALTER TABLE fine ADD CONSTRAINT fk_fine_fine_status
  FOREIGN KEY (status_code) REFERENCES fine_status (status_code);
-- NO ACTION: payment history must never be lost
ALTER TABLE payment ADD CONSTRAINT fk_payment_fine
  FOREIGN KEY (fine_id) REFERENCES fine (fine_id);
ALTER TABLE payment ADD CONSTRAINT fk_payment_payment_channel
  FOREIGN KEY (channel_code) REFERENCES payment_channel (channel_code);

-- ---------- Status of every constraint ----------
COLUMN constraint_name FORMAT A32
COLUMN table_name FORMAT A18
COLUMN type FORMAT A4
COLUMN delete_rule FORMAT A10
SELECT constraint_name, constraint_type AS type, table_name,
       status, validated, delete_rule
FROM   user_constraints
WHERE  table_name NOT LIKE 'STG%' AND table_name NOT LIKE 'BIN$%'
ORDER  BY table_name, constraint_type, constraint_name;

-- No system-generated names may remain (expect 0)
SELECT COUNT(*) AS sys_c_names
FROM   user_constraints
WHERE  constraint_name LIKE 'SYS_C%' AND table_name NOT LIKE 'BIN$%';

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
