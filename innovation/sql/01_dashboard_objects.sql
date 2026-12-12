-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VII  : innovation/sql/01_dashboard_objects.sql
-- Purpose    : Database objects used by two dashboard additions:
--              1. Repeat-offender alert list: view VW_REPEAT_OFFENDERS
--                 calls the Phase V function FN_IS_REPEAT_OFFENDER.
--              2. "Is today allowed?" banner: the clerk may EXECUTE the
--                 Phase VI function FN_DML_RESTRICTION (read-only check).
--              The rules stay in PL/SQL; the app only reads the results.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SET SERVEROUTPUT ON
SHOW CON_NAME

-- 1. Repeat offenders, measured at the data date (system_parameter
--    'data_as_of_date'), because the dataset covers September 2019.
CREATE OR REPLACE VIEW vw_repeat_offenders AS
WITH as_of AS (
  SELECT TO_DATE(fn_get_param('data_as_of_date'), 'YYYY-MM-DD') AS as_of_date
  FROM   dual
),
cit AS (
  SELECT ve.driver_id,
         COUNT(*)         AS citations,
         MAX(s.stop_date) AS last_stop_date
  FROM   vehicle ve
  JOIN   stop s      ON s.vehicle_id = ve.vehicle_id
  JOIN   violation v ON v.stop_id    = s.stop_id
  CROSS  JOIN as_of a
  WHERE  v.violation_kind = 'CITATION'
  AND    s.stop_date >  ADD_MONTHS(TRUNC(a.as_of_date),
                                   -TO_NUMBER(fn_get_param('repeat_window_months')))
  AND    s.stop_date <= TRUNC(a.as_of_date)
  GROUP  BY ve.driver_id
),
open_f AS (
  SELECT driver_id, COUNT(*) AS open_fines, SUM(balance) AS open_balance
  FROM   vw_open_fines
  GROUP  BY driver_id
)
SELECT d.driver_id,
       d.driver_state,
       c.citations,
       c.last_stop_date,
       NVL(o.open_fines, 0)   AS open_fines,
       NVL(o.open_balance, 0) AS open_balance
FROM   driver d
JOIN   cit c          ON c.driver_id = d.driver_id
LEFT   JOIN open_f o  ON o.driver_id = d.driver_id
CROSS  JOIN as_of a
WHERE  fn_is_repeat_offender(d.driver_id, a.as_of_date) = 'Y';

-- 2. Least privilege: the clerk role may read the view and run the check
GRANT SELECT  ON vw_repeat_offenders TO traffic_clerk_role;
GRANT EXECUTE ON fn_dml_restriction  TO traffic_clerk_role;

-- Check
SELECT COUNT(*) AS repeat_offenders, SUM(open_balance) AS their_open_balance
FROM   vw_repeat_offenders;

SELECT NVL(fn_dml_restriction, 'ALLOWED (weekend, not a holiday)') AS today_rule
FROM   dual;

COLUMN pdb_name FORMAT A30
COLUMN db_user  FORMAT A15
COLUMN run_at   FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
