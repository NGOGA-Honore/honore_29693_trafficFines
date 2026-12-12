-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 01_pkg_fine_service_spec.sql
-- Purpose    : Package specification. pkg_fine_service is the only door
--              the application (Streamlit) and the clerk role use. It groups
--              the payment and fine-issuing services. Public: pay_fine,
--              issue_fines_for_stop, fine_summary, and the error codes.
--              Private (body only): friendly_message, stop_exists.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE PACKAGE pkg_fine_service
IS
  -- Error codes used by the whole project (one place to read them)
  c_err_fine_missing   CONSTANT PLS_INTEGER := -20002;
  c_err_bad_amount     CONSTANT PLS_INTEGER := -20006;
  c_err_channel        CONSTANT PLS_INTEGER := -20007;
  c_err_already_paid   CONSTANT PLS_INTEGER := -20008;
  c_err_overpayment    CONSTANT PLS_INTEGER := -20009;
  c_err_stop_missing   CONSTANT PLS_INTEGER := -20012;

  -- User-defined exceptions that callers can catch by name
  e_overpayment EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_overpayment, -20009);
  e_already_paid EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_already_paid, -20008);

  -- Record a payment as ONE transaction: COMMIT on success, ROLLBACK on
  -- error. Never raises: p_status is OK or ERROR, p_message is readable.
  PROCEDURE pay_fine (
    p_fine_id      IN  fine.fine_id%TYPE,
    p_channel_code IN  payment.channel_code%TYPE,
    p_amount       IN  payment.amount%TYPE,
    p_payment_id   OUT payment.payment_id%TYPE,
    p_balance      OUT NUMBER,
    p_status       OUT VARCHAR2,
    p_message      OUT VARCHAR2
  );

  -- Issue the fines of all citations of one stop: all or nothing.
  PROCEDURE issue_fines_for_stop (
    p_stop_id      IN  stop.stop_id%TYPE,
    p_issue_date   IN  DATE,
    p_fines_issued OUT PLS_INTEGER
  );

  -- One line describing a fine, for screens and receipts
  FUNCTION fine_summary (p_fine_id IN fine.fine_id%TYPE) RETURN VARCHAR2;
END pkg_fine_service;
/
SHOW ERRORS PACKAGE pkg_fine_service
