-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 02_test_procedures.sql
-- Purpose    : Normal, edge and invalid tests of the 5 procedures.
--              All data changes are rolled back at the end; only the
--              TEST_RESULT rows stay (autonomous transaction).
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
SHOW CON_NAME
DECLARE
  v_fine_open  fine.fine_id%TYPE;
  v_fine_paid  fine.fine_id%TYPE;
  v_amount     fine.amount%TYPE;
  v_viol_cit   violation.violation_id%TYPE;
  v_viol_warn  violation.violation_id%TYPE;
  v_viol_fined violation.violation_id%TYPE;
  v_fine_id    fine.fine_id%TYPE;
  v_pay_id     payment.payment_id%TYPE;
  v_balance    NUMBER;
  v_count      NUMBER;
  v_open       PLS_INTEGER;
  v_flag       VARCHAR2(1);
  v_actual     VARCHAR2(300);
  FUNCTION err RETURN VARCHAR2 IS BEGIN RETURN 'ERROR ' || SQLCODE; END;
BEGIN
  SELECT MIN(fine_id) INTO v_fine_open FROM fine WHERE status_code = 'ISSUED' AND amount_paid = 0;
  SELECT amount INTO v_amount FROM fine WHERE fine_id = v_fine_open;
  SELECT MIN(fine_id) INTO v_fine_paid FROM fine WHERE status_code = 'PAID';
  SELECT MIN(violation_id) INTO v_viol_warn FROM violation WHERE violation_kind = 'WARNING';
  SELECT MIN(violation_id) INTO v_viol_fined FROM fine;
  -- make a citation without a fine for the test: remove one fine that has no payment
  SELECT MAX(f.violation_id) INTO v_viol_cit FROM fine f
  WHERE f.fine_id <> v_fine_open AND NOT EXISTS (SELECT 1 FROM payment p WHERE p.fine_id = f.fine_id);
  DELETE FROM fine WHERE violation_id = v_viol_cit;

  -- ===== prc_issue_fine =====
  prc_issue_fine(v_viol_cit, DATE '2019-09-10', v_fine_id);
  SELECT TO_CHAR(due_date,'YYYY-MM-DD') || ' ' || status_code INTO v_actual FROM fine WHERE fine_id = v_fine_id;
  prc_record_test('P01', 'prc_issue_fine', 'NORMAL', 'citation ' || v_viol_cit || ', 2019-09-10',
                  '2019-10-10 ISSUED', v_actual);
  BEGIN prc_issue_fine(v_viol_fined, SYSDATE, v_fine_id); v_actual := 'no error';
  EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('P02', 'prc_issue_fine', 'EDGE', 'violation already fined', 'ERROR -20005', v_actual);
  BEGIN prc_issue_fine(v_viol_warn, SYSDATE, v_fine_id); v_actual := 'no error';
  EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('P03', 'prc_issue_fine', 'INVALID', 'a WARNING violation', 'ERROR -20004', v_actual);
  BEGIN prc_issue_fine(-1, SYSDATE, v_fine_id); v_actual := 'no error';
  EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('P04', 'prc_issue_fine', 'INVALID', 'violation -1', 'ERROR -20003', v_actual);

  -- ===== prc_record_payment =====
  prc_record_payment(v_fine_open, 'MOMO', 1000, DATE '2019-09-20', v_pay_id, v_balance);
  prc_record_test('P05', 'prc_record_payment', 'NORMAL', 'fine ' || v_fine_open || ', 1000 MOMO',
                  TO_CHAR(v_amount - 1000), TO_CHAR(v_balance));
  SELECT status_code INTO v_actual FROM fine WHERE fine_id = v_fine_open;
  prc_record_test('P06', 'prc_record_payment', 'NORMAL', 'status after part payment', 'PARTPAID', v_actual);
  -- exactly the balance: boundary of the overpayment rule
  prc_record_payment(v_fine_open, 'CARD', v_amount - 1000, DATE '2019-09-21', v_pay_id, v_balance);
  SELECT v_balance || ' ' || status_code INTO v_actual FROM fine WHERE fine_id = v_fine_open;
  prc_record_test('P07', 'prc_record_payment', 'EDGE', 'pay exactly the balance', '0 PAID', v_actual);
  BEGIN prc_record_payment(v_fine_open, 'MOMO', 1, SYSDATE, v_pay_id, v_balance); v_actual := 'no error';
  EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('P08', 'prc_record_payment', 'INVALID', 'pay a PAID fine', 'ERROR -20008', v_actual);
  BEGIN prc_record_payment(v_fine_id, 'MOMO', 999999, SYSDATE, v_pay_id, v_balance); v_actual := 'no error';
  EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('P09', 'prc_record_payment', 'INVALID', 'overpayment 999999', 'ERROR -20009', v_actual);
  BEGIN prc_record_payment(v_fine_id, 'MOMO', 0, SYSDATE, v_pay_id, v_balance); v_actual := 'no error';
  EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('P10', 'prc_record_payment', 'INVALID', 'amount 0', 'ERROR -20006', v_actual);
  BEGIN prc_record_payment(v_fine_id, 'CASH', 100, SYSDATE, v_pay_id, v_balance); v_actual := 'no error';
  EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('P11', 'prc_record_payment', 'INVALID', 'closed channel CASH', 'ERROR -20007', v_actual);
  BEGIN prc_record_payment(-1, 'MOMO', 100, SYSDATE, v_pay_id, v_balance); v_actual := 'no error';
  EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('P12', 'prc_record_payment', 'INVALID', 'fine -1', 'ERROR -20002', v_actual);

  -- ===== prc_reverse_payment =====
  prc_reverse_payment(v_pay_id, v_balance);
  SELECT v_balance || ' ' || status_code INTO v_actual FROM fine WHERE fine_id = v_fine_open;
  prc_record_test('P13', 'prc_reverse_payment', 'NORMAL', 'reverse the last payment',
                  TO_CHAR(v_amount - 1000) || ' PARTPAID', v_actual);
  BEGIN prc_reverse_payment(-1, v_balance); v_actual := 'no error';
  EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('P14', 'prc_reverse_payment', 'INVALID', 'payment -1', 'ERROR -20010', v_actual);

  -- ===== prc_apply_late_surcharges (cursor + BULK COLLECT + FORALL) =====
  SELECT COUNT(*) INTO v_count FROM fine
  WHERE status_code IN ('ISSUED','PARTPAID') AND due_date < DATE '2019-10-20' AND surcharge_amount = 0;
  v_open := 5;   -- IN OUT: the counter starts at 5 and must grow by v_count
  prc_apply_late_surcharges(DATE '2019-10-20', v_open);
  prc_record_test('P15', 'prc_apply_late_surcharges', 'NORMAL', 'as of 2019-10-20, counter starts at 5',
                  TO_CHAR(v_count + 5), TO_CHAR(v_open));
  v_open := 0;
  prc_apply_late_surcharges(DATE '2019-10-20', v_open);
  prc_record_test('P16', 'prc_apply_late_surcharges', 'EDGE', 'run twice: nothing left to update', '0', TO_CHAR(v_open));
  BEGIN prc_apply_late_surcharges(NULL, v_open); v_actual := 'no error';
  EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('P17', 'prc_apply_late_surcharges', 'INVALID', 'as-of NULL', 'ERROR -20013', v_actual);

  -- ===== prc_driver_account =====
  ROLLBACK;  -- undo the test changes above before reading an account
  SELECT MIN(driver_id) INTO v_fine_id FROM vw_open_fines;
  prc_driver_account(v_fine_id, DATE '2019-10-06', v_open, v_balance, v_flag);
  SELECT COUNT(*) || ' ' || SUM(balance) INTO v_actual FROM vw_open_fines WHERE driver_id = v_fine_id;
  prc_record_test('P18', 'prc_driver_account', 'NORMAL', 'driver ' || v_fine_id || ' (has open fines)',
                  v_actual, v_open || ' ' || v_balance);
  BEGIN prc_driver_account(-1, SYSDATE, v_open, v_balance, v_flag); v_actual := 'no error';
  EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('P19', 'prc_driver_account', 'INVALID', 'driver -1', 'ERROR -20011', v_actual);

  ROLLBACK;   -- leave the data exactly as loaded
END;
/

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
