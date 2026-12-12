-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : run_phase5.sql
-- Purpose    : Run ALL Phase V scripts in order and save each output in
--              tests\results\phase5\. Start it from the repository root folder:
--   sqlplus honore_admin/<your_password>@//localhost:1521/wed_29693_honore_traffic_db "@database/run_phase5.sql"
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET TERMOUT ON
SET TRIMSPOOL ON
SET TRIMOUT ON
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';
SPOOL tests/results/phase5/01_compile_all.txt
@plsql/functions/01_fn_get_param.sql
@plsql/functions/02_fn_fine_balance.sql
@plsql/functions/03_fn_calc_late_surcharge.sql
@plsql/functions/04_fn_is_repeat_offender.sql
@plsql/functions/05_fn_channel_is_active.sql
@plsql/procedures/01_prc_issue_fine.sql
@plsql/procedures/02_prc_record_payment.sql
@plsql/procedures/03_prc_apply_late_surcharges.sql
@plsql/procedures/04_prc_reverse_payment.sql
@plsql/procedures/05_prc_driver_account.sql
@plsql/packages/01_pkg_fine_service_spec.sql
@plsql/packages/02_pkg_fine_service_body.sql
SPOOL OFF
SPOOL tests/results/phase5/analytics_01_rank_charges_by_revenue.txt
@plsql/analytics/01_rank_charges_by_revenue.sql
SPOOL OFF
SPOOL tests/results/phase5/analytics_02_running_total_collections.txt
@plsql/analytics/02_running_total_collections.sql
SPOOL OFF
SPOOL tests/results/phase5/analytics_03_lag_daily_citations.txt
@plsql/analytics/03_lag_daily_citations.sql
SPOOL OFF
SPOOL tests/results/phase5/analytics_04_unit_share_and_ntile.txt
@plsql/analytics/04_unit_share_and_ntile.sql
SPOOL OFF
SPOOL tests/results/phase5/analytics_05_driver_debt_ranking.txt
@plsql/analytics/05_driver_debt_ranking.sql
SPOOL OFF
SPOOL tests/results/phase5/test_00_test_setup.txt
@tests/phase5/00_test_setup.sql
SPOOL OFF
SPOOL tests/results/phase5/test_01_test_functions.txt
@tests/phase5/01_test_functions.sql
SPOOL OFF
SPOOL tests/results/phase5/test_02_test_procedures.txt
@tests/phase5/02_test_procedures.sql
SPOOL OFF
SPOOL tests/results/phase5/test_03_test_package.txt
@tests/phase5/03_test_package.sql
SPOOL OFF
SPOOL tests/results/phase5/test_04_test_transactions.txt
@tests/phase5/04_test_transactions.sql
SPOOL OFF
SPOOL tests/results/phase5/test_05_test_report.txt
@tests/phase5/05_test_report.sql
SPOOL OFF
EXIT
