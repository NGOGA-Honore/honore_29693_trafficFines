-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VI   : run_phase6.sql
-- Purpose    : Run ALL Phase VI scripts in order and save each output in
--              outputs\. Start it from the Phase6 folder:
--   sqlplus honore_admin/<your_password>@//localhost:1521/wed_29693_honore_traffic_db "@run_phase6.sql"
--              After it, run TKPROF on the two trace files it prints.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET TERMOUT ON
SET TRIMSPOOL ON
SET TRIMOUT ON
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';
SPOOL outputs/01_holidays.txt
@plsql/triggers/01_holidays.sql
SPOOL OFF
SPOOL outputs/02_pkg_rule_clock.txt
@plsql/triggers/02_pkg_rule_clock.sql
SPOOL OFF
SPOOL outputs/03_fn_dml_restriction.txt
@plsql/triggers/03_fn_dml_restriction.sql
SPOOL OFF
SPOOL outputs/04_prc_audit.txt
@plsql/triggers/04_prc_audit.sql
SPOOL OFF
SPOOL outputs/05_simple_triggers.txt
@plsql/triggers/05_simple_triggers.sql
SPOOL OFF
SPOOL outputs/06_compound_triggers.txt
@plsql/triggers/06_compound_triggers.sql
SPOOL OFF
SPOOL outputs/07_security.txt
@plsql/triggers/07_security.sql
SPOOL OFF
SPOOL outputs/test_01_rule_tests.txt
@tests/01_rule_tests.sql
SPOOL OFF
SPOOL outputs/test_02_security_tests.txt
@tests/02_security_tests.sql
SPOOL OFF
SPOOL outputs/trace_01_sql_trace.txt
@trace/01_sql_trace.sql
SPOOL OFF
SPOOL outputs/audit_queries.txt
@queries/audit_queries.sql
SPOOL OFF
EXIT
