-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 04_test_transactions.sql
-- Purpose    : Prove that a transaction which fails part-way leaves the
--              data unchanged (SAVEPOINT / ROLLBACK), and show COMMIT.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
SHOW CON_NAME
DECLARE
  v_before_pay  NUMBER;
  v_before_fine NUMBER;
  v_after_pay   NUMBER;
  v_after_fine  NUMBER;
  v_fine_open   fine.fine_id%TYPE;
  v_pay_id      payment.payment_id%TYPE;
  v_balance     NUMBER;
  v_stop        stop.stop_id%TYPE;
  v_n           PLS_INTEGER;
BEGIN
  SELECT COUNT(*), SUM(amount) INTO v_before_pay, v_balance FROM payment;
  SELECT SUM(amount_paid) INTO v_before_fine FROM fine;

  -- T1: two payments in one unit of work; the second one fails
  SELECT MIN(fine_id) INTO v_fine_open FROM fine WHERE status_code = 'ISSUED' AND amount_paid = 0;
  SAVEPOINT sp_two_payments;
  BEGIN
    prc_record_payment(v_fine_open, 'MOMO', 1000, SYSDATE, v_pay_id, v_balance);   -- succeeds
    prc_record_payment(v_fine_open, 'MOMO', 99999999, SYSDATE, v_pay_id, v_balance); -- fails
  EXCEPTION
    WHEN OTHERS THEN
      DBMS_OUTPUT.PUT_LINE('Second payment failed: ' || SQLERRM);
      ROLLBACK TO sp_two_payments;
  END;
  SELECT COUNT(*) INTO v_after_pay FROM payment;
  SELECT SUM(amount_paid) INTO v_after_fine FROM fine;
  prc_record_test('T01', 'transaction: 2 payments, 2nd fails', 'TXN',
                  'payments before ' || v_before_pay || ', fine total before ' || v_before_fine,
                  v_before_pay || ' ' || v_before_fine, v_after_pay || ' ' || v_after_fine);

  -- T2: issue_fines_for_stop with a stop where one citation is already fined.
  -- Remove the fine of ONE citation of a stop that has 2+ fined citations and no
  -- payments, so the first prc_issue_fine call succeeds and a later one fails.
  SELECT MIN(stop_id) INTO v_stop
  FROM  (SELECT v.stop_id
         FROM   violation v JOIN fine f ON f.violation_id = v.violation_id
         GROUP  BY v.stop_id
         HAVING COUNT(*) >= 2 AND SUM(f.amount_paid) = 0);
  DELETE FROM fine WHERE violation_id = (SELECT MIN(violation_id) FROM violation
                                         WHERE stop_id = v_stop AND violation_kind = 'CITATION');
  SELECT COUNT(*) INTO v_before_fine FROM fine;
  BEGIN
    pkg_fine_service.issue_fines_for_stop(v_stop, SYSDATE, v_n);
  EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('issue_fines_for_stop failed: ' || SQLERRM);
  END;
  SELECT COUNT(*) INTO v_after_fine FROM fine;
  prc_record_test('T02', 'transaction: issue_fines_for_stop all-or-nothing', 'TXN',
                  'stop ' || v_stop || ', 1st fine OK then duplicate', TO_CHAR(v_before_fine), TO_CHAR(v_after_fine));
  ROLLBACK;
END;
/

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
