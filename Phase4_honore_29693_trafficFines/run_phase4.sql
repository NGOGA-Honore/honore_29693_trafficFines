-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : run_phase4.sql
-- Purpose    : Run ALL Phase IV scripts in order and save each output
--              in outputs\. Start it from the Phase4 folder:
--   cd $HOME\Desktop\tafficfins\Phase4_honore_29693_trafficFines
--   sqlplus honore_admin/<your_password>@//localhost:1521/wed_29693_honore_traffic_db "@run_phase4.sql"
--              To start again from zero, first run database/ddl/00_drop_all.sql.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET TERMOUT ON
SET TRIMSPOOL ON
SET TRIMOUT ON
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';
SPOOL outputs/01_create_tables.txt
@database/ddl/01_create_tables.sql
SPOOL OFF
SPOOL outputs/02_constraints.txt
@database/ddl/02_constraints.sql
SPOOL OFF
SPOOL outputs/03_indexes.txt
@database/ddl/03_indexes.sql
SPOOL OFF
SPOOL outputs/04_views.txt
@database/ddl/04_views.sql
SPOOL OFF
SPOOL outputs/05_staging_load.txt
@database/dml/05_staging_load.sql
SPOOL OFF
-- SQL*Loader (needs the CSV made by data/scripts/arff_to_csv.py; it is already in data/staging)
-- SQL*Loader asks for the honore_admin password (not stored in GitHub).
HOST sqlldr userid=honore_admin@//localhost:1521/wed_29693_honore_traffic_db control=database/dml/05_staging.ctl data=data/staging/traffic_violations_first5000.csv log=outputs/05_sqlldr.log bad=outputs/05_sqlldr.bad
SPOOL outputs/05_staging_count.txt
SELECT COUNT(*) AS staging_rows FROM stg_traffic_raw;
SPOOL OFF
SPOOL outputs/06_clean.txt
@database/dml/06_clean.sql
SPOOL OFF
SPOOL outputs/07_load_tables.txt
@database/dml/07_load_tables.sql
SPOOL OFF
SPOOL outputs/08_constraint_tests.txt
@database/tests/08_constraint_tests.sql
SPOOL OFF
SPOOL outputs/09_cascade_tests.txt
@database/tests/09_cascade_tests.sql
SPOOL OFF
SPOOL outputs/10_validation.txt
@database/tests/10_validation.sql
SPOOL OFF
SPOOL outputs/q01_joins.txt
@queries/q01_joins.sql
SPOOL OFF
SPOOL outputs/q02_group_by.txt
@queries/q02_group_by.sql
SPOOL OFF
SPOOL outputs/q03_subqueries.txt
@queries/q03_subqueries.sql
SPOOL OFF
SPOOL outputs/q04_views.txt
@queries/q04_views.sql
SPOOL OFF
SPOOL outputs/q05_explain_plan.txt
@queries/q05_explain_plan.sql
SPOOL OFF
EXIT
