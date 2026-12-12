-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 02_fn_fine_balance.sql
-- Purpose    : CALCULATION function. Amount still owed on a fine:
--              amount + surcharge - amount_paid. Used by record_payment
--              (overpayment check), reports and the Streamlit app.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE FUNCTION fn_fine_balance (
  p_fine_id IN fine.fine_id%TYPE
) RETURN NUMBER
IS
  v_balance fine.amount%TYPE;
BEGIN
  SELECT amount + surcharge_amount - amount_paid
  INTO   v_balance
  FROM   fine
  WHERE  fine_id = p_fine_id;

  RETURN v_balance;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20002, 'Fine ' || NVL(TO_CHAR(p_fine_id), '(empty)') || ' does not exist.');
END fn_fine_balance;
/
SHOW ERRORS FUNCTION fn_fine_balance
