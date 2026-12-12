-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VI   : 02_pkg_rule_clock.sql
-- Purpose    : Package that gives the business date used by the rule.
--              Normally it is SYSDATE. For TESTS only, the owner can set
--              a test date for his own session (set_test_date), so weekend
--              and holiday behaviour can be tested on a normal weekday.
--              The clerk role is NOT granted this package.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE PACKAGE pkg_rule_clock
IS
  PROCEDURE set_test_date (p_date IN DATE);
  PROCEDURE clear_test_date;
  FUNCTION  today RETURN DATE;
  FUNCTION  is_test_mode RETURN VARCHAR2;
END pkg_rule_clock;
/
CREATE OR REPLACE PACKAGE BODY pkg_rule_clock
IS
  g_test_date DATE;   -- package state: one value per session

  PROCEDURE set_test_date (p_date IN DATE) IS
  BEGIN
    IF p_date IS NULL THEN
      RAISE_APPLICATION_ERROR(-20013, 'A test date is required.');
    END IF;
    g_test_date := TRUNC(p_date);
  END set_test_date;

  PROCEDURE clear_test_date IS
  BEGIN
    g_test_date := NULL;
  END clear_test_date;

  FUNCTION today RETURN DATE IS
  BEGIN
    RETURN NVL(g_test_date, TRUNC(SYSDATE));
  END today;

  FUNCTION is_test_mode RETURN VARCHAR2 IS
  BEGIN
    RETURN CASE WHEN g_test_date IS NULL THEN 'N' ELSE 'Y' END;
  END is_test_mode;
END pkg_rule_clock;
/
SHOW ERRORS PACKAGE BODY pkg_rule_clock

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
