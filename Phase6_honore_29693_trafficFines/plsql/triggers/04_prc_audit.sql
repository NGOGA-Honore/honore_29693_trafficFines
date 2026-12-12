-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VI   : 04_prc_audit.sql
-- Purpose    : Audit procedures.
--              prc_log_audit writes one row in AUDIT_LOG as an AUTONOMOUS
--              TRANSACTION: it commits on its own, so a DENIED attempt is
--              kept even though the trigger then cancels the change.
--              prc_enforce_dml_rule is called by every protected trigger:
--              it logs ALLOWED or DENIED and raises -20100 when denied.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE PROCEDURE prc_log_audit (
  p_table_name IN audit_log.table_name%TYPE,
  p_operation  IN audit_log.operation%TYPE,
  p_result     IN audit_log.result%TYPE,
  p_record_id  IN audit_log.record_id%TYPE DEFAULT NULL,
  p_old_value  IN audit_log.old_value%TYPE DEFAULT NULL,
  p_new_value  IN audit_log.new_value%TYPE DEFAULT NULL,
  p_message    IN audit_log.message%TYPE   DEFAULT NULL
)
IS
  PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
  INSERT INTO audit_log (table_name, operation, result, record_id, old_value,
                         new_value, message, db_user, os_user, changed_at)
  VALUES (p_table_name, p_operation, p_result, p_record_id,
          SUBSTR(p_old_value, 1, 400), SUBSTR(p_new_value, 1, 400),
          SUBSTR(p_message, 1, 300),
          SYS_CONTEXT('USERENV', 'SESSION_USER'),
          SUBSTR(SYS_CONTEXT('USERENV', 'OS_USER'), 1, 128),
          SYSTIMESTAMP);
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    RAISE;
END prc_log_audit;
/
SHOW ERRORS PROCEDURE prc_log_audit

CREATE OR REPLACE PROCEDURE prc_enforce_dml_rule (
  p_table_name IN audit_log.table_name%TYPE,
  p_operation  IN audit_log.operation%TYPE
)
IS
  v_reason VARCHAR2(300);
  v_test   VARCHAR2(40);
BEGIN
  v_reason := fn_dml_restriction(pkg_rule_clock.today);
  IF pkg_rule_clock.is_test_mode = 'Y' THEN
    v_test := ' [test date ' || TO_CHAR(pkg_rule_clock.today, 'YYYY-MM-DD') || ']';
  END IF;

  IF v_reason IS NULL THEN
    prc_log_audit(p_table_name, p_operation, 'ALLOWED',
                  p_message => 'Allowed: weekend, not a holiday' || v_test);
  ELSE
    prc_log_audit(p_table_name, p_operation, 'DENIED',
                  p_message => 'Denied: ' || v_reason || v_test);
    RAISE_APPLICATION_ERROR(-20100,
      'DENIED: ' || p_operation || ' on ' || p_table_name || ' is not allowed because ' ||
      v_reason || '. Changes are allowed only on Saturday or Sunday when it is not a public holiday.');
  END IF;
END prc_enforce_dml_rule;
/
SHOW ERRORS PROCEDURE prc_enforce_dml_rule

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
