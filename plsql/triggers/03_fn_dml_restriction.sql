-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VI   : 03_fn_dml_restriction.sql
-- Purpose    : Function that checks a date against the rule:
--              employees may not INSERT/UPDATE/DELETE on weekdays (Mon-Fri)
--              or on a public holiday of the upcoming month.
--              Returns NULL when the date is allowed, otherwise the reason.
--              Day names are read in ENGLISH so the result does not
--              depend on the language settings of the PC.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE FUNCTION fn_dml_restriction (
  p_date IN DATE DEFAULT NULL
) RETURN VARCHAR2
IS
  v_day          DATE := TRUNC(NVL(p_date, pkg_rule_clock.today));
  v_day_name     VARCHAR2(10);
  v_holiday      holidays.holiday_name%TYPE;
  v_window_start DATE;
  v_window_end   DATE;
BEGIN
  v_day_name := TO_CHAR(v_day, 'fmDay', 'NLS_DATE_LANGUAGE=ENGLISH');

  -- 1. Weekday rule
  IF TO_CHAR(v_day, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') NOT IN ('SAT', 'SUN') THEN
    RETURN 'it is a weekday (' || v_day_name || ' ' || TO_CHAR(v_day, 'YYYY-MM-DD') || ')';
  END IF;

  -- 2. Holiday rule. The holidays that count are those from the 1st day of
  --    the current month to the last day of the NEXT (upcoming) month.
  --    ADD_MONTHS and LAST_DAY handle the end of a month and of a year:
  --    on 2026-12-26 the window is 2026-12-01 .. 2027-01-31.
  v_window_start := TRUNC(v_day, 'MM');
  v_window_end   := LAST_DAY(ADD_MONTHS(v_day, 1));

  SELECT MAX(holiday_name)
  INTO   v_holiday
  FROM   holidays
  WHERE  holiday_date = v_day
  AND    holiday_date BETWEEN v_window_start AND v_window_end;

  IF v_holiday IS NOT NULL THEN
    RETURN 'it is a public holiday (' || v_holiday || ', ' || v_day_name || ' ' ||
           TO_CHAR(v_day, 'YYYY-MM-DD') || ')';
  END IF;

  RETURN NULL;   -- weekend and not a holiday: allowed
EXCEPTION
  WHEN OTHERS THEN
    -- fail closed: if the check itself breaks, the change is not allowed
    RETURN 'the date rule could not be checked (' || SQLERRM || ')';
END fn_dml_restriction;
/
SHOW ERRORS FUNCTION fn_dml_restriction

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
