-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 02_pkg_fine_service_body.sql
-- Purpose    : Package body of pkg_fine_service. friendly_message and
--              stop_exists are PRIVATE: they are not in the specification,
--              so no user or program outside the package can call them.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE PACKAGE BODY pkg_fine_service
IS
  -- PRIVATE: turn an Oracle error into a sentence a cashier understands
  FUNCTION friendly_message (p_code IN PLS_INTEGER, p_text IN VARCHAR2)
    RETURN VARCHAR2
  IS
  BEGIN
    IF p_code BETWEEN -20999 AND -20000 THEN
      -- our own message: remove the "ORA-20009: " prefix
      RETURN REGEXP_REPLACE(p_text, '^ORA-[0-9]+: ', '');
    ELSIF p_code = -1 THEN
      RETURN 'This record already exists.';
    ELSIF p_code IN (-2290, -2291, -2292) THEN
      RETURN 'The data breaks a business rule of the database (' ||
             REGEXP_SUBSTR(p_text, '\(([^)]+)\)', 1, 1, NULL, 1) || ').';
    ELSIF p_code = -54 THEN
      RETURN 'This fine is being updated by another user. Try again in a moment.';
    ELSE
      RETURN 'Unexpected error, contact the administrator: ' || p_text;
    END IF;
  END friendly_message;

  -- PRIVATE: does the stop exist?
  FUNCTION stop_exists (p_stop_id IN stop.stop_id%TYPE) RETURN BOOLEAN
  IS
    v_count PLS_INTEGER;
  BEGIN
    SELECT COUNT(*) INTO v_count FROM stop WHERE stop_id = p_stop_id;
    RETURN v_count > 0;
  END stop_exists;

  PROCEDURE pay_fine (
    p_fine_id      IN  fine.fine_id%TYPE,
    p_channel_code IN  payment.channel_code%TYPE,
    p_amount       IN  payment.amount%TYPE,
    p_payment_id   OUT payment.payment_id%TYPE,
    p_balance      OUT NUMBER,
    p_status       OUT VARCHAR2,
    p_message      OUT VARCHAR2
  )
  IS
  BEGIN
    SAVEPOINT sp_pay_fine;
    prc_record_payment(p_fine_id, p_channel_code, p_amount, SYSDATE,
                       p_payment_id, p_balance);
    COMMIT;
    p_status  := 'OK';
    p_message := 'Payment ' || p_payment_id || ' recorded. Balance left: ' ||
                 p_balance || ' RWF.';
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK TO sp_pay_fine;
      p_payment_id := NULL;
      p_balance    := NULL;
      p_status     := 'ERROR';
      p_message    := friendly_message(SQLCODE, SQLERRM);
  END pay_fine;

  PROCEDURE issue_fines_for_stop (
    p_stop_id      IN  stop.stop_id%TYPE,
    p_issue_date   IN  DATE,
    p_fines_issued OUT PLS_INTEGER
  )
  IS
    v_fine_id fine.fine_id%TYPE;
  BEGIN
    IF NOT stop_exists(p_stop_id) THEN
      RAISE_APPLICATION_ERROR(c_err_stop_missing, 'Stop ' || NVL(TO_CHAR(p_stop_id), '(empty)') || ' does not exist.');
    END IF;

    SAVEPOINT sp_issue_stop;
    p_fines_issued := 0;
    FOR r IN (SELECT violation_id FROM violation
              WHERE  stop_id = p_stop_id AND violation_kind = 'CITATION'
              ORDER  BY violation_id) LOOP
      prc_issue_fine(r.violation_id, p_issue_date, v_fine_id);
      p_fines_issued := p_fines_issued + 1;
    END LOOP;
  EXCEPTION
    WHEN OTHERS THEN
      -- one fine failed: cancel the fines already issued for this stop
      IF SQLCODE <> c_err_stop_missing THEN
        ROLLBACK TO sp_issue_stop;
      END IF;
      p_fines_issued := 0;
      RAISE;
  END issue_fines_for_stop;

  FUNCTION fine_summary (p_fine_id IN fine.fine_id%TYPE) RETURN VARCHAR2
  IS
    v_text VARCHAR2(400);
  BEGIN
    SELECT 'Fine ' || f.fine_id || ' | ' || fs.status_name || ' | ' || v.charge_code ||
           ' (' || vt.severity || ') | due ' || TO_CHAR(f.due_date, 'YYYY-MM-DD') ||
           ' | balance ' || (f.amount + f.surcharge_amount - f.amount_paid) || ' RWF'
    INTO   v_text
    FROM   fine f
    JOIN   fine_status fs    ON fs.status_code = f.status_code
    JOIN   violation v       ON v.violation_id = f.violation_id
    JOIN   violation_type vt ON vt.charge_code = v.charge_code
    WHERE  f.fine_id = p_fine_id;
    RETURN v_text;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RETURN 'Fine ' || NVL(TO_CHAR(p_fine_id), '(empty)') || ' does not exist.';
  END fine_summary;
END pkg_fine_service;
/
SHOW ERRORS PACKAGE BODY pkg_fine_service
