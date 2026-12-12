-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 04_prc_reverse_payment.sql
-- Purpose    : Reverse (cancel) a payment entered by mistake: delete the
--              payment, take its amount off the fine and set the status
--              again. Both changes succeed or fail together: a SAVEPOINT
--              is set first and the procedure rolls back to it on error.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE PROCEDURE prc_reverse_payment (
  p_payment_id IN  payment.payment_id%TYPE,
  p_balance    OUT NUMBER
)
IS
  v_fine_id payment.fine_id%TYPE;
  v_amount  payment.amount%TYPE;
BEGIN
  SAVEPOINT sp_reverse_payment;

  SELECT fine_id, amount INTO v_fine_id, v_amount
  FROM   payment WHERE payment_id = p_payment_id FOR UPDATE;

  DELETE FROM payment WHERE payment_id = p_payment_id;

  UPDATE fine
  SET    amount_paid = amount_paid - v_amount,
         status_code = CASE
                         WHEN surcharge_amount > 0         THEN 'OVERDUE'
                         WHEN amount_paid - v_amount > 0   THEN 'PARTPAID'
                         ELSE 'ISSUED'
                       END
  WHERE  fine_id = v_fine_id
  RETURNING amount + surcharge_amount - amount_paid INTO p_balance;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20010, 'Payment ' || NVL(TO_CHAR(p_payment_id), '(empty)') || ' does not exist.');
  WHEN OTHERS THEN
    ROLLBACK TO sp_reverse_payment;
    RAISE;
END prc_reverse_payment;
/
SHOW ERRORS PROCEDURE prc_reverse_payment
