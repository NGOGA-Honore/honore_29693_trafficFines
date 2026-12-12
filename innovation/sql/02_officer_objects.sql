-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VII  : innovation/sql/02_officer_objects.sql
-- Purpose    : Police officer login for the app.
--              * procedure prc_officer_issue_fine: the officer stops a
--                vehicle and cites one charge; the procedure records the
--                STOP, the VIOLATION (CITATION) and issues the FINE through
--                prc_issue_fine, all in one transaction.
--              * view vw_officer_vehicles: vehicle and driver lookup.
--              * role TRAFFIC_OFFICER_ROLE and user honore_officer
--                (least privilege: the officer cannot pay fines and cannot
--                read the audit log; the clerk cannot issue fines).
--              The weekday/holiday rule (Phase VI triggers) still applies.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SET SERVEROUTPUT ON
SHOW CON_NAME

-- 1. Lookup view for the officer: vehicle, driver and car details
CREATE OR REPLACE VIEW vw_officer_vehicles AS
SELECT ve.vehicle_id, ve.driver_id, d.driver_state, ve.reg_state,
       ve.make, ve.model, ve.color, ve.model_year
FROM   vehicle ve
JOIN   driver  d ON d.driver_id = ve.driver_id
WITH READ ONLY CONSTRAINT vw_officer_vehicles_ro;

-- 2. Officer procedure: stop + citation + fine in one transaction
CREATE OR REPLACE PROCEDURE prc_officer_issue_fine (
  p_vehicle_id   IN  vehicle.vehicle_id%TYPE,
  p_charge_code  IN  violation_type.charge_code%TYPE,
  p_unit_id      IN  agency_unit.unit_id%TYPE,
  p_location     IN  stop.location_text%TYPE,
  p_stop_id      OUT stop.stop_id%TYPE,
  p_violation_id OUT violation.violation_id%TYPE,
  p_fine_id      OUT fine.fine_id%TYPE,
  p_message      OUT VARCHAR2
)
IS
  v_count PLS_INTEGER;
BEGIN
  SAVEPOINT sp_officer_fine;

  SELECT COUNT(*) INTO v_count FROM vehicle WHERE vehicle_id = p_vehicle_id;
  IF v_count = 0 THEN
    RAISE_APPLICATION_ERROR(-20031, 'Vehicle ' || NVL(TO_CHAR(p_vehicle_id), '(empty)') || ' does not exist.');
  END IF;

  SELECT COUNT(*) INTO v_count FROM violation_type WHERE charge_code = p_charge_code;
  IF v_count = 0 THEN
    RAISE_APPLICATION_ERROR(-20032, 'Charge ' || NVL(p_charge_code, '(empty)') || ' is not in the fine schedule.');
  END IF;

  IF TRIM(p_location) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20033, 'The location of the stop is required.');
  END IF;

  INSERT INTO stop (source_seq_id, vehicle_id, unit_id, stop_date, stop_time,
                    location_text)
  VALUES ('APP-' || LOWER(RAWTOHEX(SYS_GUID())), p_vehicle_id, p_unit_id,
          TRUNC(SYSDATE), TO_CHAR(SYSDATE, 'HH24:MI'), SUBSTR(TRIM(p_location), 1, 60))
  RETURNING stop_id INTO p_stop_id;

  INSERT INTO violation (stop_id, charge_code, violation_kind)
  VALUES (p_stop_id, p_charge_code, 'CITATION')
  RETURNING violation_id INTO p_violation_id;

  prc_issue_fine(p_violation_id, SYSDATE, p_fine_id);

  COMMIT;
  p_message := 'Fine ' || p_fine_id || ' issued (stop ' || p_stop_id ||
               ', violation ' || p_violation_id || ').';
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK TO sp_officer_fine;
    p_stop_id := NULL; p_violation_id := NULL; p_fine_id := NULL;
    RAISE;
END prc_officer_issue_fine;
/
SHOW ERRORS PROCEDURE prc_officer_issue_fine

-- 3. Role and user (re-runnable)
BEGIN EXECUTE IMMEDIATE 'DROP USER honore_officer CASCADE';
EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -1918 THEN RAISE; END IF; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP ROLE traffic_officer_role';
EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -1919 THEN RAISE; END IF; END;
/
CREATE ROLE traffic_officer_role;
GRANT EXECUTE ON prc_officer_issue_fine    TO traffic_officer_role;
GRANT SELECT  ON vw_officer_vehicles       TO traffic_officer_role;
GRANT SELECT  ON violation_type            TO traffic_officer_role;
GRANT SELECT  ON agency_unit               TO traffic_officer_role;
GRANT SELECT  ON vw_fine_details           TO traffic_officer_role;
GRANT SELECT  ON vw_open_fines             TO traffic_officer_role;
GRANT SELECT  ON vw_repeat_offenders       TO traffic_officer_role;
GRANT EXECUTE ON fn_count_fines_by_status  TO traffic_officer_role;
GRANT EXECUTE ON fn_dml_restriction        TO traffic_officer_role;

-- The officer password is typed when the script runs; it is not stored in GitHub.
SET VERIFY OFF
ACCEPT officer_password CHAR PROMPT 'Password for honore_officer: ' HIDE
CREATE USER honore_officer IDENTIFIED BY "&&officer_password"
  DEFAULT TABLESPACE traffic_data QUOTA 0 ON traffic_data;
GRANT CREATE SESSION        TO honore_officer;
GRANT traffic_officer_role  TO honore_officer;

-- 4. Checks
COLUMN grantee FORMAT A22
COLUMN table_name FORMAT A26
COLUMN privilege FORMAT A10
SELECT grantee, table_name, privilege FROM user_tab_privs_made
WHERE  grantee = 'TRAFFIC_OFFICER_ROLE' ORDER BY table_name;

SELECT object_name, object_type, status FROM user_objects
WHERE  object_name IN ('PRC_OFFICER_ISSUE_FINE', 'VW_OFFICER_VEHICLES');

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
