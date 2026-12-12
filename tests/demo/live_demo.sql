-- ============================================================================
-- File     : live_demo.sql
-- Phase    : VII - Live demonstration and defence (Task 6, steps 2 to 4)
-- Student  : NGOGA Honore            Student ID : 29693
-- Group    : wed
-- Project  : TrafficFineTrack (repository honore_29693_trafficFines)
-- Course   : INSY 8311 - Database Development with PL/SQL
-- Run as   : honore_admin, connected to wed_29693_honore_traffic_db
--            SQL Developer: open this file and press F5 (Run Script).
-- What it shows, in the order of the brief:
--   2. the PDB name and the connected user
--   3. one FUNCTION and one PROCEDURE, and the result in the tables
--   4. a denied action (weekday rule) and the DENIED row in the audit log
-- Note: step 3 records a REAL payment of 500 RWF on one open fine. On a
--       weekday or a holiday the rule denies it (that is correct behaviour).
-- ============================================================================
SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON

PROMPT ===== Step 2: my PDB and my user =====
COLUMN pdb_name FORMAT A30
COLUMN db_user  FORMAT A15
COLUMN run_at   FORMAT A20
COLUMN rule_day FORMAT A30
SELECT SYS_CONTEXT('USERENV', 'CON_NAME')            AS pdb_name,
       USER                                          AS db_user,
       TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS')     AS run_at,
       TO_CHAR(pkg_rule_clock.today, 'Day YYYY-MM-DD',
               'NLS_DATE_LANGUAGE=ENGLISH')          AS rule_day
FROM   dual;

PROMPT ===== Step 3a: choose one open fine (balance of at least 500 RWF) =====
VARIABLE v_fine_id NUMBER
VARIABLE v_channel VARCHAR2(10)
BEGIN
  SELECT MIN(fine_id) INTO :v_fine_id
  FROM   vw_open_fines
  WHERE  balance >= 500;

  -- an ACTIVE payment channel (inactive channels are refused by the package)
  SELECT MIN(channel_code) INTO :v_channel
  FROM   vw_active_channels;
END;
/
PRINT v_fine_id
PRINT v_channel

PROMPT ===== Step 3b: FUNCTIONS - balance and summary of that fine =====
COLUMN balance_rwf FORMAT 999,999,990
COLUMN summary     FORMAT A110
SELECT fn_fine_balance(:v_fine_id)              AS balance_rwf,
       pkg_fine_service.fine_summary(:v_fine_id) AS summary
FROM   dual;

PROMPT ===== Step 3c: the fine row BEFORE the payment =====
SELECT fine_id, status_code, amount, surcharge_amount, amount_paid, due_date
FROM   fine
WHERE  fine_id = :v_fine_id;

PROMPT ===== Step 3d: PROCEDURE pkg_fine_service.pay_fine (500 RWF) =====
VARIABLE v_payment_id NUMBER
DECLARE
  v_balance NUMBER;
  v_status  VARCHAR2(10);
  v_message VARCHAR2(400);
BEGIN
  pkg_fine_service.pay_fine(
    p_fine_id      => :v_fine_id,
    p_channel_code => :v_channel,
    p_amount       => 500,
    p_payment_id   => :v_payment_id,
    p_balance      => v_balance,
    p_status       => v_status,
    p_message      => v_message);
  DBMS_OUTPUT.PUT_LINE('Status : ' || v_status);
  DBMS_OUTPUT.PUT_LINE('Message: ' || v_message);
END;
/

PROMPT ===== Step 3e: the result in my tables (FINE and PAYMENT) =====
SELECT fine_id, status_code, amount, surcharge_amount, amount_paid,
       fn_fine_balance(fine_id) AS balance_rwf
FROM   fine
WHERE  fine_id = :v_fine_id;

SELECT payment_id, fine_id, channel_code, amount,
       TO_CHAR(payment_date, 'YYYY-MM-DD HH24:MI') AS paid_at
FROM   payment
WHERE  fine_id = :v_fine_id
ORDER  BY payment_id;

PROMPT ===== Step 4a: pretend today is Monday 2026-12-14 (session only) =====
EXEC pkg_rule_clock.set_test_date(DATE '2026-12-14')
SELECT TO_CHAR(pkg_rule_clock.today, 'Day YYYY-MM-DD',
               'NLS_DATE_LANGUAGE=ENGLISH') AS rule_day
FROM   dual;

PROMPT ===== Step 4b: try an UPDATE on a weekday: the trigger must DENY it =====
-- Expected: ORA-20xxx DENIED: UPDATE on FINE is not allowed ... (weekday)
UPDATE fine
SET    due_date = due_date
WHERE  fine_id = :v_fine_id;

PROMPT ===== Step 4c: back to the real date =====
ROLLBACK;
EXEC pkg_rule_clock.clear_test_date

PROMPT ===== Step 4d: the audit log keeps the attempts, ALLOWED and DENIED =====
COLUMN audit_id   FORMAT 99999
COLUMN db_user    FORMAT A14
COLUMN table_name FORMAT A10
COLUMN operation  FORMAT A9
COLUMN result     FORMAT A8
COLUMN changed_at FORMAT A19
COLUMN message    FORMAT A70
SELECT audit_id, db_user, table_name, operation, result,
       TO_CHAR(changed_at, 'YYYY-MM-DD HH24:MI:SS') AS changed_at,
       SUBSTR(message, 1, 70) AS message
FROM   audit_log
ORDER  BY audit_id DESC
FETCH FIRST 6 ROWS ONLY;

PROMPT ===== End of live demo =====
