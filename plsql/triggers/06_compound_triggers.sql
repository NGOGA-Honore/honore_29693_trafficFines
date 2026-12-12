-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VI   : 06_compound_triggers.sql
-- Purpose    : COMPOUND triggers on FINE and PAYMENT.
--              BEFORE STATEMENT : weekday / holiday rule (log + block)
--              AFTER EACH ROW   : remember each changed row (old -> new)
--              AFTER STATEMENT  : write the row details to AUDIT_LOG and,
--                                 for PAYMENT, check no fine is overpaid.
--              Reading PAYMENT/FINE inside a row trigger on the same table
--              raises ORA-04091 (mutating table); a compound trigger keeps
--              the rows in memory and checks them after the statement.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE TRIGGER trg_payment_compound
FOR INSERT OR UPDATE OR DELETE ON payment
COMPOUND TRIGGER
  TYPE t_row IS RECORD (
    payment_id payment.payment_id%TYPE,
    fine_id    payment.fine_id%TYPE,
    old_value  VARCHAR2(200),
    new_value  VARCHAR2(200));
  TYPE t_rows IS TABLE OF t_row INDEX BY PLS_INTEGER;
  g_rows      t_rows;
  g_operation VARCHAR2(10);

  BEFORE STATEMENT IS
  BEGIN
    g_rows.DELETE;
    g_operation := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    prc_enforce_dml_rule('PAYMENT', g_operation);
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
    i PLS_INTEGER := g_rows.COUNT + 1;
  BEGIN
    g_rows(i).payment_id := NVL(:NEW.payment_id, :OLD.payment_id);
    g_rows(i).fine_id    := NVL(:NEW.fine_id, :OLD.fine_id);
    IF NOT INSERTING THEN
      g_rows(i).old_value := 'fine=' || :OLD.fine_id || ' amount=' || :OLD.amount ||
                             ' channel=' || :OLD.channel_code;
    END IF;
    IF NOT DELETING THEN
      g_rows(i).new_value := 'fine=' || :NEW.fine_id || ' amount=' || :NEW.amount ||
                             ' channel=' || :NEW.channel_code;
    END IF;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
    v_paid  NUMBER;
    v_due   NUMBER;
  BEGIN
    FOR i IN 1 .. g_rows.COUNT LOOP
      -- overpayment check across ALL payments of the fine (not possible
      -- in a row-level trigger on PAYMENT: mutating table)
      IF g_operation <> 'DELETE' THEN
        SELECT NVL(SUM(amount), 0) INTO v_paid FROM payment WHERE fine_id = g_rows(i).fine_id;
        SELECT amount + surcharge_amount INTO v_due FROM fine WHERE fine_id = g_rows(i).fine_id;
        IF v_paid > v_due THEN
          prc_log_audit('PAYMENT', g_operation, 'DENIED', g_rows(i).payment_id,
                        g_rows(i).old_value, g_rows(i).new_value,
                        'Denied: payments ' || v_paid || ' exceed fine total ' || v_due);
          RAISE_APPLICATION_ERROR(-20009, 'DENIED: fine ' || g_rows(i).fine_id ||
            ' would be overpaid (' || v_paid || ' paid, ' || v_due || ' due).');
        END IF;
      END IF;
      prc_log_audit('PAYMENT', g_operation, 'ALLOWED', g_rows(i).payment_id,
                    g_rows(i).old_value, g_rows(i).new_value, 'Row changed');
    END LOOP;
    g_rows.DELETE;
  END AFTER STATEMENT;
END trg_payment_compound;
/
SHOW ERRORS TRIGGER trg_payment_compound

CREATE OR REPLACE TRIGGER trg_fine_compound
FOR INSERT OR UPDATE OR DELETE ON fine
COMPOUND TRIGGER
  TYPE t_row IS RECORD (
    fine_id   fine.fine_id%TYPE,
    old_value VARCHAR2(200),
    new_value VARCHAR2(200));
  TYPE t_rows IS TABLE OF t_row INDEX BY PLS_INTEGER;
  g_rows      t_rows;
  g_operation VARCHAR2(10);

  BEFORE STATEMENT IS
  BEGIN
    g_rows.DELETE;
    g_operation := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    prc_enforce_dml_rule('FINE', g_operation);
  END BEFORE STATEMENT;

  BEFORE EACH ROW IS
  BEGIN
    -- a PAID fine is closed: its amount may not change any more
    IF UPDATING AND :OLD.status_code = 'PAID'
       AND (:NEW.amount <> :OLD.amount OR :NEW.surcharge_amount <> :OLD.surcharge_amount) THEN
      RAISE_APPLICATION_ERROR(-20008, 'DENIED: fine ' || :OLD.fine_id ||
                                      ' is already paid; its amount cannot change.');
    END IF;
  END BEFORE EACH ROW;

  AFTER EACH ROW IS
    i PLS_INTEGER := g_rows.COUNT + 1;
  BEGIN
    g_rows(i).fine_id := NVL(:NEW.fine_id, :OLD.fine_id);
    IF NOT INSERTING THEN
      g_rows(i).old_value := 'status=' || :OLD.status_code || ' paid=' || :OLD.amount_paid ||
                             ' surcharge=' || :OLD.surcharge_amount;
    END IF;
    IF NOT DELETING THEN
      g_rows(i).new_value := 'status=' || :NEW.status_code || ' paid=' || :NEW.amount_paid ||
                             ' surcharge=' || :NEW.surcharge_amount;
    END IF;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
  BEGIN
    FOR i IN 1 .. g_rows.COUNT LOOP
      prc_log_audit('FINE', g_operation, 'ALLOWED', g_rows(i).fine_id,
                    g_rows(i).old_value, g_rows(i).new_value, 'Row changed');
    END LOOP;
    g_rows.DELETE;
  END AFTER STATEMENT;
END trg_fine_compound;
/
SHOW ERRORS TRIGGER trg_fine_compound

COLUMN trigger_name FORMAT A26
COLUMN triggering_event FORMAT A28
COLUMN table_name FORMAT A12
SELECT trigger_name, trigger_type, triggering_event, table_name, status
FROM   user_triggers ORDER BY table_name, trigger_name;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
