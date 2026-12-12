-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 04_fn_is_repeat_offender.sql
-- Purpose    : VALIDATION function. Returns Y when the driver has at
--              least repeat_threshold citations in the last
--              repeat_window_months months before p_as_of, else N.
--              Called by prc_driver_account and the officer screen.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE FUNCTION fn_is_repeat_offender (
  p_driver_id IN driver.driver_id%TYPE,
  p_as_of     IN DATE DEFAULT SYSDATE
) RETURN VARCHAR2
IS
  v_exists      PLS_INTEGER;
  v_threshold   PLS_INTEGER;
  v_months      PLS_INTEGER;
  v_citations   PLS_INTEGER;
BEGIN
  SELECT COUNT(*) INTO v_exists FROM driver WHERE driver_id = p_driver_id;
  IF v_exists = 0 THEN
    RAISE_APPLICATION_ERROR(-20011, 'Driver ' || NVL(TO_CHAR(p_driver_id), '(empty)') || ' does not exist.');
  END IF;

  v_threshold := TO_NUMBER(fn_get_param('repeat_threshold'));
  v_months    := TO_NUMBER(fn_get_param('repeat_window_months'));

  SELECT COUNT(*)
  INTO   v_citations
  FROM   vehicle ve
  JOIN   stop s      ON s.vehicle_id = ve.vehicle_id
  JOIN   violation v ON v.stop_id    = s.stop_id
  WHERE  ve.driver_id      = p_driver_id
  AND    v.violation_kind  = 'CITATION'
  AND    s.stop_date      >  ADD_MONTHS(TRUNC(p_as_of), -v_months)
  AND    s.stop_date      <= TRUNC(p_as_of);

  RETURN CASE WHEN v_citations >= v_threshold THEN 'Y' ELSE 'N' END;
EXCEPTION
  WHEN VALUE_ERROR THEN
    RAISE_APPLICATION_ERROR(-20014, 'Repeat-offender rules in SYSTEM_PARAMETER are not numbers.');
END fn_is_repeat_offender;
/
SHOW ERRORS FUNCTION fn_is_repeat_offender
