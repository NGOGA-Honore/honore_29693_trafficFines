-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 01_test_functions.sql
-- Purpose    : Normal, edge and invalid tests of the 5 functions.
--              Results are saved in TEST_RESULT (see 05_test_report.sql).
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
SHOW CON_NAME
DECLARE
  v_fine_paid    fine.fine_id%TYPE;
  v_fine_open    fine.fine_id%TYPE;
  v_due          DATE;
  v_driver_rep   driver.driver_id%TYPE;
  v_driver_one   driver.driver_id%TYPE;
  v_actual       VARCHAR2(300);
  v_amount       fine.amount%TYPE;
  FUNCTION err RETURN VARCHAR2 IS BEGIN RETURN 'ERROR ' || SQLCODE; END;
BEGIN
  SELECT MIN(fine_id) INTO v_fine_paid FROM fine WHERE status_code = 'PAID';
  SELECT MIN(fine_id) INTO v_fine_open FROM fine WHERE status_code = 'ISSUED' AND amount_paid = 0;
  SELECT due_date, amount INTO v_due, v_amount FROM fine WHERE fine_id = v_fine_open;
  -- a driver with the most citations, and a driver with exactly one
  SELECT driver_id INTO v_driver_rep FROM (
    SELECT ve.driver_id, COUNT(*) c FROM vehicle ve JOIN stop s ON s.vehicle_id = ve.vehicle_id
    JOIN violation v ON v.stop_id = s.stop_id WHERE v.violation_kind = 'CITATION'
    GROUP BY ve.driver_id ORDER BY c DESC, ve.driver_id) WHERE ROWNUM = 1;
  SELECT driver_id INTO v_driver_one FROM (
    SELECT ve.driver_id FROM vehicle ve JOIN stop s ON s.vehicle_id = ve.vehicle_id
    JOIN violation v ON v.stop_id = s.stop_id WHERE v.violation_kind = 'CITATION'
    GROUP BY ve.driver_id HAVING COUNT(*) = 1 ORDER BY ve.driver_id) WHERE ROWNUM = 1;

  -- fn_get_param
  prc_record_test('F01', 'fn_get_param', 'NORMAL', 'due_days', '30', fn_get_param('due_days'));
  prc_record_test('F02', 'fn_get_param', 'EDGE', '''  DUE_DAYS '' (case, spaces)', '30', fn_get_param('  DUE_DAYS '));
  BEGIN v_actual := fn_get_param('no_such_rule'); EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('F03', 'fn_get_param', 'INVALID', 'no_such_rule', 'ERROR -20001', v_actual);

  -- fn_fine_balance
  prc_record_test('F04', 'fn_fine_balance', 'NORMAL', 'open fine ' || v_fine_open,
                  TO_CHAR(v_amount), TO_CHAR(fn_fine_balance(v_fine_open)));
  prc_record_test('F05', 'fn_fine_balance', 'EDGE', 'paid fine ' || v_fine_paid, '0', TO_CHAR(fn_fine_balance(v_fine_paid)));
  BEGIN v_actual := fn_fine_balance(-1); EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('F06', 'fn_fine_balance', 'INVALID', 'fine -1', 'ERROR -20002', v_actual);

  -- fn_calc_late_surcharge: boundary is the due date itself
  prc_record_test('F07', 'fn_calc_late_surcharge', 'NORMAL', 'open fine, due+1',
                  '10000', TO_CHAR(fn_calc_late_surcharge(v_fine_open, v_due + 1)));
  prc_record_test('F08', 'fn_calc_late_surcharge', 'EDGE', 'open fine, ON the due date',
                  '0', TO_CHAR(fn_calc_late_surcharge(v_fine_open, v_due)));
  prc_record_test('F09', 'fn_calc_late_surcharge', 'EDGE', 'paid fine, 1 year late',
                  '0', TO_CHAR(fn_calc_late_surcharge(v_fine_paid, v_due + 365)));
  BEGIN v_actual := fn_calc_late_surcharge(v_fine_open, NULL); EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('F10', 'fn_calc_late_surcharge', 'INVALID', 'as-of date NULL', 'ERROR -20013', v_actual);

  -- fn_is_repeat_offender (threshold 3 citations in 12 months)
  prc_record_test('F11', 'fn_is_repeat_offender', 'NORMAL', 'driver ' || v_driver_rep || ' (most citations)',
                  'Y', fn_is_repeat_offender(v_driver_rep, DATE '2019-10-06'));
  prc_record_test('F12', 'fn_is_repeat_offender', 'NORMAL', 'driver ' || v_driver_one || ' (1 citation)',
                  'N', fn_is_repeat_offender(v_driver_one, DATE '2019-10-06'));
  prc_record_test('F13', 'fn_is_repeat_offender', 'EDGE', 'driver ' || v_driver_rep || ', date 2021 (outside window)',
                  'N', fn_is_repeat_offender(v_driver_rep, DATE '2021-01-01'));
  BEGIN v_actual := fn_is_repeat_offender(-5); EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('F14', 'fn_is_repeat_offender', 'INVALID', 'driver -5', 'ERROR -20011', v_actual);

  -- fn_channel_is_active
  prc_record_test('F15', 'fn_channel_is_active', 'NORMAL', 'MOMO', 'Y', fn_channel_is_active('MOMO'));
  prc_record_test('F16', 'fn_channel_is_active', 'EDGE', ''' momo '' (lower case, spaces)', 'Y', fn_channel_is_active(' momo '));
  prc_record_test('F17', 'fn_channel_is_active', 'EDGE', 'CASH (closed channel)', 'N', fn_channel_is_active('CASH'));
  BEGIN v_actual := fn_channel_is_active('BITCOIN'); EXCEPTION WHEN OTHERS THEN v_actual := err; END;
  prc_record_test('F18', 'fn_channel_is_active', 'INVALID', 'BITCOIN', 'ERROR -20007', v_actual);
END;
/

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
