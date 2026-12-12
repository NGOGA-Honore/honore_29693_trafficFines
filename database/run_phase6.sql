-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VI   : run_phase6.sql
-- Purpose    : Run ALL Phase VI scripts in order and save each output in
--              tests\results\phase6\. Start it from the repository root folder:
--   sqlplus honore_admin/<your_password>@//localhost:1521/wed_29693_honore_traffic_db "@database/run_phase6.sql"
--              After it, run TKPROF on the two trace files it prints.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET TERMOUT ON
SET TRIMSPOOL ON
SET TRIMOUT ON
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';
SPOOL tests/results/phase6/01_holidays.txt
@plsql/triggers/01_holidays.sql
SPOOL OFF
SPOOL tests/results/phase6/02_pkg_rule_clock.txt
@plsql/triggers/02_pkg_rule_clock.sql
SPOOL OFF
SPOOL tests/results/phase6/03_fn_dml_restriction.txt
@plsql/triggers/03_fn_dml_restriction.sql
SPOOL OFF
SPOOL tests/results/phase6/04_prc_audit.txt
@plsql/triggers/04_prc_audit.sql
SPOOL OFF
SPOOL tests/results/phase6/05_simple_triggers.txt
@plsql/triggers/05_simple_triggers.sql
SPOOL OFF
SPOOL tests/results/phase6/06_compound_triggers.txt
@plsql/triggers/06_compound_triggers.sql
SPOOL OFF
SPOOL tests/results/phase6/07_security.txt
@plsql/triggers/07_security.sql
SPOOL OFF
SPOOL tests/results/phase6/test_01_rule_tests.txt
@tests/phase6/01_rule_tests.sql
SPOOL OFF
SPOOL tests/results/phase6/test_02_security_tests.txt
@tests/phase6/02_security_tests.sql
SPOOL OFF
SPOOL tests/results/phase6/trace_01_sql_trace.txt
@trace/01_sql_trace.sql
SPOOL OFF
SPOOL tests/results/phase6/audit_queries.txt
@queries/audit_queries.sql
SPOOL OFF
EXIT
