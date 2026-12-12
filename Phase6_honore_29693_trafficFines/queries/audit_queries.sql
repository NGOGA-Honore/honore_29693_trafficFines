-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VI   : queries/audit_queries.sql
-- Purpose    : Audit log queries: latest attempts, denied attempts,
--              totals per user / table / result, and row-level history.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET LINESIZE 220
SET PAGESIZE 100
SHOW CON_NAME
COLUMN db_user FORMAT A14
COLUMN table_name FORMAT A10
COLUMN operation FORMAT A7
COLUMN result FORMAT A7
COLUMN message FORMAT A90
COLUMN old_value FORMAT A40
COLUMN new_value FORMAT A40

-- 1. The 30 latest attempts (allowed and denied)
SELECT audit_id, TO_CHAR(changed_at, 'YYYY-MM-DD HH24:MI:SS') AS changed_at, db_user,
       table_name, operation, result, message
FROM   audit_log ORDER BY audit_id DESC FETCH FIRST 30 ROWS ONLY;

-- 2. All DENIED attempts
SELECT audit_id, TO_CHAR(changed_at, 'YYYY-MM-DD HH24:MI:SS') AS changed_at, db_user,
       table_name, operation, message
FROM   audit_log WHERE result = 'DENIED' ORDER BY audit_id;

-- 3. Attempts per user, table and result
SELECT db_user, table_name, result, COUNT(*) AS attempts
FROM   audit_log
WHERE  message NOT LIKE 'Row changed%'
GROUP  BY db_user, table_name, result
ORDER  BY db_user, table_name, result;

-- 4. Row-level history (old -> new values) written by the compound triggers
SELECT audit_id, table_name, operation, record_id, old_value, new_value
FROM   audit_log WHERE message = 'Row changed'
ORDER  BY audit_id DESC FETCH FIRST 20 ROWS ONLY;

-- 5. Upcoming holidays: from today to the end of next month
SELECT TO_CHAR(holiday_date, 'YYYY-MM-DD DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS holiday, holiday_name
FROM   holidays
WHERE  holiday_date BETWEEN TRUNC(SYSDATE) AND LAST_DAY(ADD_MONTHS(TRUNC(SYSDATE), 1))
ORDER  BY holiday_date;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
