-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 01_prc_issue_fine.sql
-- Purpose    : Issue the fine for one cited violation. IN: violation id
--              and issue date. OUT: the new fine id. Amount comes from the
--              fine schedule, due date from the due_days rule.
--              No COMMIT: the caller decides (see plsql/README.md Q5).
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE PROCEDURE prc_issue_fine (
  p_violation_id IN  violation.violation_id%TYPE,
  p_issue_date   IN  DATE DEFAULT SYSDATE,
  p_fine_id      OUT fine.fine_id%TYPE
)
IS
  v_kind      violation.violation_kind%TYPE;
  v_base_fine violation_type.base_fine%TYPE;
  v_due_days  PLS_INTEGER;
  e_not_citation EXCEPTION;
BEGIN
  IF p_issue_date IS NULL THEN
    RAISE_APPLICATION_ERROR(-20013, 'The issue date is required.');
  END IF;

  SELECT v.violation_kind, vt.base_fine
  INTO   v_kind, v_base_fine
  FROM   violation v
  JOIN   violation_type vt ON vt.charge_code = v.charge_code
  WHERE  v.violation_id = p_violation_id;

  IF v_kind <> 'CITATION' THEN
    RAISE e_not_citation;
  END IF;

  v_due_days := TO_NUMBER(fn_get_param('due_days'));

  INSERT INTO fine (violation_id, status_code, amount, surcharge_amount,
                    amount_paid, issue_date, due_date)
  VALUES (p_violation_id, 'ISSUED', v_base_fine, 0, 0,
          TRUNC(p_issue_date), TRUNC(p_issue_date) + v_due_days)
  RETURNING fine_id INTO p_fine_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20003, 'Violation ' || NVL(TO_CHAR(p_violation_id), '(empty)') || ' does not exist.');
  WHEN e_not_citation THEN
    RAISE_APPLICATION_ERROR(-20004, 'Violation ' || p_violation_id || ' is a ' || v_kind ||
                                    ', not a citation: no fine can be issued.');
  WHEN DUP_VAL_ON_INDEX THEN
    RAISE_APPLICATION_ERROR(-20005, 'Violation ' || p_violation_id || ' already has a fine.');
END prc_issue_fine;
/
SHOW ERRORS PROCEDURE prc_issue_fine
