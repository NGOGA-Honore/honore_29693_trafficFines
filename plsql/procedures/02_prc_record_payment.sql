-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 02_prc_record_payment.sql
-- Purpose    : Record one payment against a fine (the main task of the
--              system and of the Streamlit app). IN: fine, channel, amount,
--              date. OUT: new payment id and the balance left.
--              Rules: amount > 0, channel active, fine not already paid,
--              no overpayment. Locks the fine row (FOR UPDATE) so two
--              cashiers cannot pay the same fine at the same moment.
--              No COMMIT: pkg_fine_service.pay_fine commits.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE PROCEDURE prc_record_payment (
  p_fine_id      IN  fine.fine_id%TYPE,
  p_channel_code IN  payment.channel_code%TYPE,
  p_amount       IN  payment.amount%TYPE,
  p_payment_date IN  DATE DEFAULT SYSDATE,
  p_payment_id   OUT payment.payment_id%TYPE,
  p_balance      OUT NUMBER
)
IS
  v_fine        fine%ROWTYPE;
  v_balance     NUMBER;
  v_new_status  fine.status_code%TYPE;
  e_bad_amount  EXCEPTION;
  e_closed_chan EXCEPTION;
  e_already_paid EXCEPTION;
  e_overpayment EXCEPTION;
BEGIN
  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE e_bad_amount;
  END IF;
  IF fn_channel_is_active(p_channel_code) <> 'Y' THEN
    RAISE e_closed_chan;
  END IF;

  SELECT * INTO v_fine FROM fine WHERE fine_id = p_fine_id FOR UPDATE;

  IF v_fine.status_code = 'PAID' THEN
    RAISE e_already_paid;
  END IF;

  v_balance := v_fine.amount + v_fine.surcharge_amount - v_fine.amount_paid;
  IF p_amount > v_balance THEN
    RAISE e_overpayment;
  END IF;

  INSERT INTO payment (fine_id, channel_code, amount, payment_date)
  VALUES (p_fine_id, UPPER(TRIM(p_channel_code)), p_amount, NVL(p_payment_date, SYSDATE))
  RETURNING payment_id INTO p_payment_id;

  UPDATE payment SET reference_no = 'PAY-' || LPAD(p_payment_id, 6, '0')
  WHERE  payment_id = p_payment_id;

  p_balance := v_balance - p_amount;
  v_new_status := CASE
                    WHEN p_balance = 0 THEN 'PAID'
                    WHEN v_fine.status_code = 'OVERDUE' THEN 'OVERDUE'
                    ELSE 'PARTPAID'
                  END;

  UPDATE fine
  SET    amount_paid = amount_paid + p_amount,
         status_code = v_new_status
  WHERE  fine_id = p_fine_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20002, 'Fine ' || NVL(TO_CHAR(p_fine_id), '(empty)') || ' does not exist.');
  WHEN e_bad_amount THEN
    RAISE_APPLICATION_ERROR(-20006, 'The amount must be greater than zero.');
  WHEN e_closed_chan THEN
    RAISE_APPLICATION_ERROR(-20007, 'Payment channel ' || p_channel_code || ' is closed.');
  WHEN e_already_paid THEN
    RAISE_APPLICATION_ERROR(-20008, 'Fine ' || p_fine_id || ' is already paid.');
  WHEN e_overpayment THEN
    RAISE_APPLICATION_ERROR(-20009, 'Overpayment refused: the balance of fine ' || p_fine_id ||
                                    ' is ' || v_balance || ' RWF, the amount was ' || p_amount || ' RWF.');
END prc_record_payment;
/
SHOW ERRORS PROCEDURE prc_record_payment
