-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : 05_staging_load.sql
-- Purpose    : Create the staging table STG_TRAFFIC_RAW. Every column
--              is text (VARCHAR2) so no row is rejected during the load.
--              The rows are then loaded with SQL*Loader (05_staging.ctl).
-- Steps (PowerShell, in the Phase4 folder):
--   1. py data\scripts\arff_to_csv.py data\raw\Traffic_violations_first5000.arff data\staging\traffic_violations_first5000.csv
--   2. sqlplus honore_admin/<your_password>@//localhost:1521/wed_29693_honore_traffic_db "@database\dml\05_staging_load.sql"
--   3. sqlldr honore_admin/<your_password>@//localhost:1521/wed_29693_honore_traffic_db control=database\dml\05_staging.ctl data=data\staging\traffic_violations_first5000.csv log=outputs\05_sqlldr.log bad=outputs\05_sqlldr.bad
--   4. Run the check at the end of this file again (expect 5152 rows).
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME

CREATE TABLE stg_traffic_raw (
  load_row_no              NUMBER(6)     CONSTRAINT nn_stg_traffic_raw_row_no NOT NULL,
  seqid                    VARCHAR2(200),
  date_of_stop             VARCHAR2(200),
  time_of_stop             VARCHAR2(200),
  agency                   VARCHAR2(200),
  subagency                VARCHAR2(200),
  description              VARCHAR2(200),
  location                 VARCHAR2(200),
  latitude                 VARCHAR2(200),
  longitude                VARCHAR2(200),
  accident                 VARCHAR2(200),
  belts                    VARCHAR2(200),
  personal_injury          VARCHAR2(200),
  property_damage          VARCHAR2(200),
  fatal                    VARCHAR2(200),
  commercial_license       VARCHAR2(200),
  hazmat                   VARCHAR2(200),
  commercial_vehicle       VARCHAR2(200),
  alcohol                  VARCHAR2(200),
  work_zone                VARCHAR2(200),
  search_conducted         VARCHAR2(200),
  search_disposition       VARCHAR2(200),
  search_outcome           VARCHAR2(200),
  search_reason            VARCHAR2(200),
  search_reason_for_stop   VARCHAR2(200),
  search_type              VARCHAR2(200),
  search_arrest_reason     VARCHAR2(200),
  state                    VARCHAR2(200),
  vehicletype              VARCHAR2(200),
  year                     VARCHAR2(200),
  make                     VARCHAR2(200),
  model                    VARCHAR2(200),
  color                    VARCHAR2(200),
  violation_type           VARCHAR2(200),
  charge                   VARCHAR2(200),
  article                  VARCHAR2(200),
  contributed_to_accident  VARCHAR2(200),
  race                     VARCHAR2(200),
  gender                   VARCHAR2(200),
  driver_city              VARCHAR2(200),
  driver_state             VARCHAR2(200),
  dl_state                 VARCHAR2(200),
  arrest_type              VARCHAR2(200),
  geolocation              VARCHAR2(200),
  CONSTRAINT pk_stg_traffic_raw PRIMARY KEY (load_row_no) USING INDEX TABLESPACE traffic_idx
) TABLESPACE traffic_data;

COMMENT ON TABLE stg_traffic_raw IS 'Staging copy of data/raw/Traffic_violations_first5000.arff, all columns as text';

-- After SQL*Loader: rows in staging (expect 5152, the records in the raw file)
SELECT COUNT(*) AS staging_rows FROM stg_traffic_raw;

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
