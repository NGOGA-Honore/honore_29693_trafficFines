-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VI   : tests/01_rule_tests.sql
-- Purpose    : Tests of the weekday / holiday rule and of the audit log.
--              pkg_rule_clock.set_test_date fixes the business date for this
--              session only, so weekend and holiday cases can be tested on a
--              weekday. Every change is rolled back; audit rows stay
--              (autonomous transaction).
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SET LINESIZE 220
SET PAGESIZE 100
SET SERVEROUTPUT ON
SHOW CON_NAME
WHENEVER SQLERROR CONTINUE
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';

-- 0. What the function says for some dates
COLUMN day_checked FORMAT A16
COLUMN result FORMAT A110
SELECT TO_CHAR(d, 'YYYY-MM-DD DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS day_checked,
       NVL(fn_dml_restriction(d), 'ALLOWED') AS result
FROM  (SELECT DATE '2026-12-09' AS d FROM dual UNION ALL   -- Wednesday
       SELECT DATE '2026-12-12' FROM dual UNION ALL        -- Saturday
       SELECT DATE '2026-12-13' FROM dual UNION ALL        -- Sunday
       SELECT DATE '2026-12-25' FROM dual UNION ALL        -- Friday + Christmas
       SELECT DATE '2026-12-26' FROM dual UNION ALL        -- Saturday + Boxing Day
       SELECT DATE '2027-01-02' FROM dual UNION ALL        -- Saturday + New Year holiday (upcoming month)
       SELECT DATE '2027-01-03' FROM dual)                 -- Sunday
ORDER  BY d;

-- Today, with the real clock
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS real_today,
       NVL(fn_dml_restriction(SYSDATE), 'ALLOWED') AS result FROM dual;

-- ===== TEST 1: WEEKDAY (Wednesday 2026-12-09): INSERT, UPDATE, DELETE denied =====
EXEC pkg_rule_clock.set_test_date(DATE '2026-12-09')
INSERT INTO payment (fine_id, channel_code, amount) VALUES (5, 'MOMO', 1000);
UPDATE fine SET status_code = status_code WHERE fine_id = 5;
DELETE FROM stop WHERE stop_id = -1;
INSERT INTO driver (driver_state, license_state) VALUES ('MD', 'MD');

-- ===== TEST 2: WEEKEND (Saturday 2026-12-12): INSERT allowed =====
EXEC pkg_rule_clock.set_test_date(DATE '2026-12-12')
INSERT INTO driver (driver_state, license_state) VALUES ('MD', 'MD');
DECLARE
  v_pay NUMBER; v_bal NUMBER; v_fine NUMBER;
BEGIN
  SELECT MIN(fine_id) INTO v_fine FROM fine WHERE status_code = 'ISSUED' AND amount_paid = 0;
  prc_record_payment(v_fine, 'MOMO', 1000, DATE '2026-12-12', v_pay, v_bal);
  DBMS_OUTPUT.PUT_LINE('Saturday payment ' || v_pay || ' on fine ' || v_fine || ' accepted, balance ' || v_bal);
END;
/
ROLLBACK;

-- ===== TEST 3: HOLIDAY on a weekend (Saturday 2026-12-26 Boxing Day): denied =====
EXEC pkg_rule_clock.set_test_date(DATE '2026-12-26')
INSERT INTO driver (driver_state, license_state) VALUES ('MD', 'MD');

-- ===== TEST 4: HOLIDAY of the upcoming month (Saturday 2027-01-02): denied =====
EXEC pkg_rule_clock.set_test_date(DATE '2027-01-02')
INSERT INTO payment (fine_id, channel_code, amount) VALUES (5, 'MOMO', 1000);

-- ===== TEST 5: compound trigger blocks an overpayment (on an allowed day) =====
EXEC pkg_rule_clock.set_test_date(DATE '2026-12-12')
INSERT INTO payment (fine_id, channel_code, amount)
SELECT fine_id, 'MOMO', amount + surcharge_amount + 1 FROM fine WHERE status_code = 'ISSUED' AND ROWNUM = 1;
-- and a paid fine cannot change its amount
UPDATE fine SET amount = amount + 1 WHERE status_code = 'PAID' AND ROWNUM = 1;
ROLLBACK;

EXEC pkg_rule_clock.clear_test_date

-- ===== TEST 6: every attempt is in the audit log, with user and result =====
COLUMN changed_at FORMAT A19
COLUMN db_user FORMAT A14
COLUMN table_name FORMAT A10
COLUMN operation FORMAT A7
COLUMN result FORMAT A7
COLUMN message FORMAT A95
SELECT audit_id, TO_CHAR(changed_at, 'YYYY-MM-DD HH24:MI:SS') AS changed_at, db_user,
       table_name, operation, result, message
FROM   audit_log
WHERE  changed_at > SYSTIMESTAMP - INTERVAL '10' MINUTE
AND    message NOT LIKE 'Row changed%'
ORDER  BY audit_id;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
