-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : run_phase4.sql
-- Purpose    : Run ALL Phase IV scripts in order and save each output
--              in tests\results\phase4\. Start it from the repository root folder:
--   cd honore_29693_trafficFines
--   sqlplus honore_admin/<your_password>@//localhost:1521/wed_29693_honore_traffic_db "@database/run_phase4.sql"
--              To start again from zero, first run database/ddl/00_drop_all.sql.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET TERMOUT ON
SET TRIMSPOOL ON
SET TRIMOUT ON
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';
SPOOL tests/results/phase4/01_create_tables.txt
@database/ddl/01_create_tables.sql
SPOOL OFF
SPOOL tests/results/phase4/02_constraints.txt
@database/ddl/02_constraints.sql
SPOOL OFF
SPOOL tests/results/phase4/03_indexes.txt
@database/ddl/03_indexes.sql
SPOOL OFF
SPOOL tests/results/phase4/04_views.txt
@database/ddl/04_views.sql
SPOOL OFF
SPOOL tests/results/phase4/05_staging_load.txt
@database/dml/05_staging_load.sql
SPOOL OFF
-- SQL*Loader asks for the honore_admin password (not stored in GitHub).
-- SQL*Loader (needs the CSV made by data/scripts/arff_to_csv.py; it is already in data/staging)
HOST sqlldr userid=honore_admin@//localhost:1521/wed_29693_honore_traffic_db control=database/dml/05_staging.ctl data=data/staging/traffic_violations_first5000.csv log=tests/results/phase4/05_sqlldr.log bad=tests/results/phase4/05_sqlldr.bad
SPOOL tests/results/phase4/05_staging_count.txt
SELECT COUNT(*) AS staging_rows FROM stg_traffic_raw;
SPOOL OFF
SPOOL tests/results/phase4/06_clean.txt
@database/dml/06_clean.sql
SPOOL OFF
SPOOL tests/results/phase4/07_load_tables.txt
@database/dml/07_load_tables.sql
SPOOL OFF
SPOOL tests/results/phase4/08_constraint_tests.txt
@tests/phase4/08_constraint_tests.sql
SPOOL OFF
SPOOL tests/results/phase4/09_cascade_tests.txt
@tests/phase4/09_cascade_tests.sql
SPOOL OFF
SPOOL tests/results/phase4/10_validation.txt
@tests/phase4/10_validation.sql
SPOOL OFF
SPOOL tests/results/phase4/q01_joins.txt
@queries/q01_joins.sql
SPOOL OFF
SPOOL tests/results/phase4/q02_group_by.txt
@queries/q02_group_by.sql
SPOOL OFF
SPOOL tests/results/phase4/q03_subqueries.txt
@queries/q03_subqueries.sql
SPOOL OFF
SPOOL tests/results/phase4/q04_views.txt
@queries/q04_views.sql
SPOOL OFF
SPOOL tests/results/phase4/q05_explain_plan.txt
@queries/q05_explain_plan.sql
SPOOL OFF
EXIT
