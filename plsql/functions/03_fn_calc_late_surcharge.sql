-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 03_fn_calc_late_surcharge.sql
-- Purpose    : CALCULATION function. Late surcharge a fine should carry
--              on a given date: the late_fee parameter when the fine is
--              unpaid after its due date, otherwise 0. Called by
--              prc_apply_late_surcharges and by reports.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE FUNCTION fn_calc_late_surcharge (
  p_fine_id IN fine.fine_id%TYPE,
  p_as_of   IN DATE DEFAULT SYSDATE
) RETURN NUMBER
IS
  v_due_date    fine.due_date%TYPE;
  v_amount      fine.amount%TYPE;
  v_amount_paid fine.amount_paid%TYPE;
BEGIN
  IF p_as_of IS NULL THEN
    RAISE_APPLICATION_ERROR(-20013, 'The as-of date is required.');
  END IF;

  SELECT due_date, amount, amount_paid
  INTO   v_due_date, v_amount, v_amount_paid
  FROM   fine
  WHERE  fine_id = p_fine_id;

  -- Paid in full (base amount) or not yet late: no surcharge.
  -- The due date itself is still on time (late = strictly after due_date).
  IF v_amount_paid >= v_amount OR TRUNC(p_as_of) <= v_due_date THEN
    RETURN 0;
  END IF;

  RETURN TO_NUMBER(fn_get_param('late_fee'));
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20002, 'Fine ' || NVL(TO_CHAR(p_fine_id), '(empty)') || ' does not exist.');
  WHEN VALUE_ERROR THEN
    RAISE_APPLICATION_ERROR(-20014, 'Business rule late_fee is not a number.');
END fn_calc_late_surcharge;
/
SHOW ERRORS FUNCTION fn_calc_late_surcharge
