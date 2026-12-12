-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 05_prc_driver_account.sql
-- Purpose    : Account view of one driver for the cashier and the
--              officer: number of open fines, total balance and the
--              repeat-offender flag. IN: driver id and date. OUT: three values.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE PROCEDURE prc_driver_account (
  p_driver_id     IN  driver.driver_id%TYPE,
  p_as_of         IN  DATE DEFAULT SYSDATE,
  p_open_fines    OUT PLS_INTEGER,
  p_total_balance OUT NUMBER,
  p_repeat_flag   OUT VARCHAR2
)
IS
BEGIN
  -- also checks that the driver exists (error -20011)
  p_repeat_flag := fn_is_repeat_offender(p_driver_id, p_as_of);

  SELECT COUNT(*), NVL(SUM(f.amount + f.surcharge_amount - f.amount_paid), 0)
  INTO   p_open_fines, p_total_balance
  FROM   fine f
  JOIN   violation v ON v.violation_id = f.violation_id
  JOIN   stop s      ON s.stop_id      = v.stop_id
  JOIN   vehicle ve  ON ve.vehicle_id  = s.vehicle_id
  WHERE  ve.driver_id = p_driver_id
  AND    f.status_code <> 'PAID';
EXCEPTION
  WHEN OTHERS THEN
    -- our own business errors (-20000 to -20999) pass through unchanged
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(-20099, 'The account of driver ' || p_driver_id ||
                                    ' could not be read: ' || SQLERRM);
END prc_driver_account;
/
SHOW ERRORS PROCEDURE prc_driver_account
