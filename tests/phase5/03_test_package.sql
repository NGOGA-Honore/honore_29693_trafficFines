-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 03_test_package.sql
-- Purpose    : Tests of pkg_fine_service: public procedures and function,
--              and proof that the private functions cannot be called.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
SHOW CON_NAME
DECLARE
  v_fine_open  fine.fine_id%TYPE;
  v_amount     fine.amount%TYPE;
  v_pay_id     payment.payment_id%TYPE;
  v_balance    NUMBER;
  v_status     VARCHAR2(10);
  v_message    VARCHAR2(300);
  v_stop       stop.stop_id%TYPE;
  v_n          PLS_INTEGER;
  v_actual     VARCHAR2(300);
  v_paid_before fine.amount_paid%TYPE;
  FUNCTION err RETURN VARCHAR2 IS BEGIN RETURN 'ERROR ' || SQLCODE; END;
BEGIN
  SELECT MIN(fine_id) INTO v_fine_open FROM fine WHERE status_code = 'ISSUED' AND amount_paid = 0;
  SELECT amount INTO v_amount FROM fine WHERE fine_id = v_fine_open;

  -- pay_fine: overpayment is refused with a readable message, no exception
  pkg_fine_service.pay_fine(v_fine_open, 'MOMO', v_amount + 1, v_pay_id, v_balance, v_status, v_message);
  prc_record_test('K01', 'pkg_fine_service.pay_fine', 'INVALID', 'overpayment by 1 RWF',
                  'ERROR Overpayment refused', v_status || ' ' || v_message);
  pkg_fine_service.pay_fine(v_fine_open, 'BITCOIN', 100, v_pay_id, v_balance, v_status, v_message);
  prc_record_test('K02', 'pkg_fine_service.pay_fine', 'INVALID', 'unknown channel',
                  'ERROR Payment channel "BITCOIN" does not exist', v_status || ' ' || v_message);
  -- nothing was saved by the failed calls
  SELECT amount_paid INTO v_paid_before FROM fine WHERE fine_id = v_fine_open;
  prc_record_test('K03', 'pkg_fine_service.pay_fine', 'TXN', 'fine after 2 failed payments', '0', TO_CHAR(v_paid_before));

  -- fine_summary
  v_actual := pkg_fine_service.fine_summary(v_fine_open);
  prc_record_test('K04', 'pkg_fine_service.fine_summary', 'NORMAL', 'fine ' || v_fine_open,
                  'Fine ' || v_fine_open || ' | Issued', v_actual);
  prc_record_test('K05', 'pkg_fine_service.fine_summary', 'INVALID', 'fine -1',
                  'Fine -1 does not exist', pkg_fine_service.fine_summary(-1));

  -- issue_fines_for_stop: a stop whose citations already have fines -> all or nothing
  SELECT MIN(v.stop_id) INTO v_stop FROM violation v JOIN fine f ON f.violation_id = v.violation_id;
  BEGIN pkg_fine_service.issue_fines_for_stop(v_stop, SYSDATE, v_n); v_actual := 'no error';
  EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('K06', 'pkg_fine_service.issue_fines_for_stop', 'EDGE', 'stop already fined', 'ERROR -20005', v_actual);
  BEGIN pkg_fine_service.issue_fines_for_stop(-1, SYSDATE, v_n); v_actual := 'no error';
  EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('K07', 'pkg_fine_service.issue_fines_for_stop', 'INVALID', 'stop -1', 'ERROR -20012', v_actual);
  -- named user-defined exception from the package spec
  BEGIN
    prc_record_payment(v_fine_open, 'MOMO', v_amount + 1, SYSDATE, v_pay_id, v_balance);
    v_actual := 'no error';
  EXCEPTION WHEN pkg_fine_service.e_overpayment THEN v_actual := 'caught e_overpayment';
  END;
  prc_record_test('K08', 'pkg_fine_service.e_overpayment', 'INVALID', 'catch the error by name', 'caught e_overpayment', v_actual);
  ROLLBACK;
END;
/

-- Private function: calling it from outside must fail (ORA-00904 in SQL,
-- PLS-00302 in PL/SQL). The errors below are EXPECTED: friendly_message
-- is not in the package specification.
SELECT pkg_fine_service.friendly_message(-1, 'x') FROM dual;
BEGIN
  DBMS_OUTPUT.PUT_LINE(pkg_fine_service.friendly_message(-1, 'x'));
END;
/

-- Normal pay_fine test (it COMMITs, so it is undone with prc_reverse_payment)
DECLARE
  v_fine_open fine.fine_id%TYPE;
  v_pay_id    payment.payment_id%TYPE;
  v_balance   NUMBER;
  v_status    VARCHAR2(10);
  v_message   VARCHAR2(300);
BEGIN
  SELECT MIN(fine_id) INTO v_fine_open FROM fine WHERE status_code = 'ISSUED' AND amount_paid = 0;
  pkg_fine_service.pay_fine(v_fine_open, 'MOMO', 2000, v_pay_id, v_balance, v_status, v_message);
  prc_record_test('K09', 'pkg_fine_service.pay_fine', 'NORMAL', 'fine ' || v_fine_open || ', 2000 MOMO',
                  'OK Payment', v_status || ' ' || v_message);
  prc_reverse_payment(v_pay_id, v_balance);
  UPDATE fine SET status_code = 'ISSUED' WHERE fine_id = v_fine_open AND amount_paid = 0;
  COMMIT;
END;
/

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
