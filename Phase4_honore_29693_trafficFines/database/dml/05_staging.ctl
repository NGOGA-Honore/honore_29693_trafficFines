-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : 05_staging.ctl  (SQL*Loader control file)
-- Loads data\staging\traffic_violations_first5000.csv into STG_TRAFFIC_RAW.
-- All values stay text. load_row_no keeps the order of the raw file.
-- ============================================================
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET UTF8
TRUNCATE
INTO TABLE stg_traffic_raw
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  load_row_no RECNUM,
  seqid                    CHAR(200),
  date_of_stop             CHAR(200),
  time_of_stop             CHAR(200),
  agency                   CHAR(200),
  subagency                CHAR(200),
  description              CHAR(200),
  location                 CHAR(200),
  latitude                 CHAR(200),
  longitude                CHAR(200),
  accident                 CHAR(200),
  belts                    CHAR(200),
  personal_injury          CHAR(200),
  property_damage          CHAR(200),
  fatal                    CHAR(200),
  commercial_license       CHAR(200),
  hazmat                   CHAR(200),
  commercial_vehicle       CHAR(200),
  alcohol                  CHAR(200),
  work_zone                CHAR(200),
  search_conducted         CHAR(200),
  search_disposition       CHAR(200),
  search_outcome           CHAR(200),
  search_reason            CHAR(200),
  search_reason_for_stop   CHAR(200),
  search_type              CHAR(200),
  search_arrest_reason     CHAR(200),
  state                    CHAR(200),
  vehicletype              CHAR(200),
  year                     CHAR(200),
  make                     CHAR(200),
  model                    CHAR(200),
  color                    CHAR(200),
  violation_type           CHAR(200),
  charge                   CHAR(200),
  article                  CHAR(200),
  contributed_to_accident  CHAR(200),
  race                     CHAR(200),
  gender                   CHAR(200),
  driver_city              CHAR(200),
  driver_state             CHAR(200),
  dl_state                 CHAR(200),
  arrest_type              CHAR(200),
  geolocation              CHAR(200)
)
