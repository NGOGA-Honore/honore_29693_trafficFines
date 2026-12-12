-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 01_fn_get_param.sql
-- Purpose    : LOOKUP function. Returns the value of a business rule from
--              SYSTEM_PARAMETER so no rule value is written in the code.
--              Called by every other subprogram (due_days, late_fee, ...).
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE FUNCTION fn_get_param (
  p_param_name IN system_parameter.param_name%TYPE
) RETURN system_parameter.param_value%TYPE
IS
  v_value system_parameter.param_value%TYPE;
BEGIN
  IF p_param_name IS NULL THEN
    RAISE_APPLICATION_ERROR(-20001, 'Parameter name is required.');
  END IF;

  SELECT param_value
  INTO   v_value
  FROM   system_parameter
  WHERE  param_name = LOWER(TRIM(p_param_name));

  RETURN v_value;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20001,
      'Business rule "' || p_param_name || '" is not set in SYSTEM_PARAMETER.');
END fn_get_param;
/
SHOW ERRORS FUNCTION fn_get_param
