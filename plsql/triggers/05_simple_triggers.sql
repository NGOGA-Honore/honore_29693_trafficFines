-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VI   : 05_simple_triggers.sql
-- Purpose    : SIMPLE statement-level triggers on DRIVER, VEHICLE, STOP,
--              VIOLATION and HOLIDAYS. They fire once per statement (also
--              when no row is changed) and apply the weekday / holiday rule.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE TRIGGER trg_driver_dml_rule
BEFORE INSERT OR UPDATE OR DELETE ON driver
BEGIN
  prc_enforce_dml_rule('DRIVER', CASE WHEN INSERTING THEN 'INSERT'
                                      WHEN UPDATING  THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
CREATE OR REPLACE TRIGGER trg_vehicle_dml_rule
BEFORE INSERT OR UPDATE OR DELETE ON vehicle
BEGIN
  prc_enforce_dml_rule('VEHICLE', CASE WHEN INSERTING THEN 'INSERT'
                                       WHEN UPDATING  THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
CREATE OR REPLACE TRIGGER trg_stop_dml_rule
BEFORE INSERT OR UPDATE OR DELETE ON stop
BEGIN
  prc_enforce_dml_rule('STOP', CASE WHEN INSERTING THEN 'INSERT'
                                    WHEN UPDATING  THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
CREATE OR REPLACE TRIGGER trg_violation_dml_rule
BEFORE INSERT OR UPDATE OR DELETE ON violation
BEGIN
  prc_enforce_dml_rule('VIOLATION', CASE WHEN INSERTING THEN 'INSERT'
                                         WHEN UPDATING  THEN 'UPDATE' ELSE 'DELETE' END);
END;
/
-- Simple ROW-level trigger: keep holiday dates whole days and log each change
CREATE OR REPLACE TRIGGER trg_holidays_row
BEFORE INSERT OR UPDATE ON holidays
FOR EACH ROW
BEGIN
  :NEW.holiday_date := TRUNC(:NEW.holiday_date);
  :NEW.created_by   := SYS_CONTEXT('USERENV', 'SESSION_USER');
END;
/
SELECT trigger_name, trigger_type, triggering_event, table_name, status
FROM   user_triggers ORDER BY table_name;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
