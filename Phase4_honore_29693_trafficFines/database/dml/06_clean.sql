-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : 06_clean.sql
-- Purpose    : Clean the staging data into STG_TRAFFIC_CLEAN and record
--              how many rows each cleaning step changed in STG_CLEAN_LOG.
--              The raw staging table STG_TRAFFIC_RAW is never changed.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON
SHOW CON_NAME
-- Same number format on every PC (decimal point in the raw file)
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

CREATE TABLE stg_clean_log (
  step_no      NUMBER(2)     CONSTRAINT nn_stg_clean_log_step_no NOT NULL,
  step_name    VARCHAR2(120) CONSTRAINT nn_stg_clean_log_step_name NOT NULL,
  rows_changed NUMBER(8)     CONSTRAINT nn_stg_clean_log_rows_changed NOT NULL,
  logged_at    DATE          DEFAULT SYSDATE CONSTRAINT nn_stg_clean_log_logged_at NOT NULL,
  CONSTRAINT pk_stg_clean_log PRIMARY KEY (step_no) USING INDEX TABLESPACE traffic_idx
) TABLESPACE traffic_data;

-- Step 1: copy only the columns the design uses and TRIM every text value.
-- (race, gender, driver_city and the search columns are not loaded: see dataset card)
CREATE TABLE stg_traffic_clean TABLESPACE traffic_data AS
SELECT load_row_no,
       TRIM(seqid)                    AS seqid,
       TRIM(date_of_stop)             AS date_txt,
       TRIM(time_of_stop)             AS time_txt,
       TRIM(agency)                   AS agency,
       TRIM(subagency)                AS subagency,
       TRIM(description)              AS description,
       TRIM(location)                 AS location,
       TRIM(latitude)                 AS lat_txt,
       TRIM(longitude)                AS lon_txt,
       TRIM(accident)                 AS accident,
       TRIM(fatal)                    AS fatal,
       TRIM(state)                    AS reg_state,
       TRIM(vehicletype)              AS vehicle_type,
       TRIM(year)                     AS year_txt,
       TRIM(make)                     AS make,
       TRIM(model)                    AS model,
       TRIM(color)                    AS color,
       TRIM(violation_type)           AS violation_kind,
       TRIM(charge)                   AS charge_code,
       TRIM(article)                  AS article,
       TRIM(contributed_to_accident)  AS contributed,
       TRIM(driver_state)             AS driver_state,
       TRIM(dl_state)                 AS license_state,
       CAST(NULL AS DATE)             AS stop_date,
       CAST(NULL AS VARCHAR2(5))      AS stop_time,
       CAST(NULL AS NUMBER(9,6))      AS latitude,
       CAST(NULL AS NUMBER(9,6))      AS longitude,
       CAST(NULL AS NUMBER(4))        AS model_year
FROM   stg_traffic_raw;

ALTER TABLE stg_traffic_clean ADD CONSTRAINT pk_stg_traffic_clean
  PRIMARY KEY (load_row_no) USING INDEX TABLESPACE traffic_idx;

-- CREATE TABLE AS SELECT copies the NOT NULL rule of load_row_no from
-- stg_traffic_raw with a system name (SYS_C...). Give it a proper name.
BEGIN
  FOR c IN (SELECT constraint_name FROM user_constraints
            WHERE  table_name = 'STG_TRAFFIC_CLEAN'
            AND    constraint_type = 'C'
            AND    constraint_name LIKE 'SYS_C%'
            AND    search_condition_vc LIKE '%LOAD_ROW_NO%') LOOP
    EXECUTE IMMEDIATE 'ALTER TABLE stg_traffic_clean RENAME CONSTRAINT '
                      || c.constraint_name || ' TO nn_stg_traffic_clean_load_row_no';
  END LOOP;
END;
/

INSERT INTO stg_clean_log (step_no, step_name, rows_changed)
SELECT 1, 'TRIM spaces from text values (rows with at least one value changed)', COUNT(*)
FROM   stg_traffic_raw r
WHERE  r.seqid <> TRIM(r.seqid) OR r.subagency <> TRIM(r.subagency)
   OR  r.description <> TRIM(r.description) OR r.location <> TRIM(r.location)
   OR  r.make <> TRIM(r.make) OR r.model <> TRIM(r.model)
   OR  r.charge <> TRIM(r.charge) OR r.color <> TRIM(r.color);

-- Step 2: convert types. Date MM/DD/YYYY, time HH24:MI, coordinates, year.
DECLARE
  v_rows NUMBER;
BEGIN
  UPDATE stg_traffic_clean
  SET    stop_date  = TO_DATE(date_txt, 'MM/DD/YYYY'),
         stop_time  = SUBSTR(time_txt, 1, 5),
         latitude   = ROUND(TO_NUMBER(lat_txt), 6),
         longitude  = ROUND(TO_NUMBER(lon_txt), 6),
         model_year = TO_NUMBER(year_txt);
  v_rows := SQL%ROWCOUNT;
  INSERT INTO stg_clean_log (step_no, step_name, rows_changed)
  VALUES (2, 'Convert date, time, latitude, longitude and year from text', v_rows);
END;
/

-- Step 3: coordinates 0,0 are "no position", not a real place -> NULL
DECLARE
  v_rows NUMBER;
BEGIN
  UPDATE stg_traffic_clean
  SET    latitude = NULL, longitude = NULL
  WHERE  latitude = 0 AND longitude = 0;
  v_rows := SQL%ROWCOUNT;
  INSERT INTO stg_clean_log (step_no, step_name, rows_changed)
  VALUES (3, 'Coordinates 0/0 set to NULL (unknown position)', v_rows);
END;
/

-- Step 4: impossible vehicle years (0 or outside 1950-2027) -> NULL
DECLARE
  v_rows NUMBER;
BEGIN
  UPDATE stg_traffic_clean
  SET    model_year = NULL
  WHERE  model_year IS NOT NULL AND model_year NOT BETWEEN 1950 AND 2027;
  v_rows := SQL%ROWCOUNT;
  INSERT INTO stg_clean_log (step_no, step_name, rows_changed)
  VALUES (4, 'Vehicle year 0 or outside 1950-2027 set to NULL', v_rows);
END;
/

-- Step 5: text flags Yes/No and True/False -> Y/N; outcome in capitals
DECLARE
  v_rows NUMBER;
BEGIN
  UPDATE stg_traffic_clean
  SET    accident       = CASE UPPER(accident) WHEN 'YES' THEN 'Y' ELSE 'N' END,
         fatal          = CASE UPPER(fatal)    WHEN 'YES' THEN 'Y' ELSE 'N' END,
         contributed    = CASE UPPER(contributed) WHEN 'TRUE' THEN 'Y' ELSE 'N' END,
         violation_kind = UPPER(violation_kind);
  v_rows := SQL%ROWCOUNT;
  INSERT INTO stg_clean_log (step_no, step_name, rows_changed)
  VALUES (5, 'Flags Yes/No, True/False converted to Y/N; outcome upper case', v_rows);
END;
/

-- Step 6: vehicle type "02 - Automobile" -> "Automobile" (code prefix removed)
DECLARE
  v_rows NUMBER;
BEGIN
  UPDATE stg_traffic_clean
  SET    vehicle_type = REGEXP_REPLACE(vehicle_type, '^[0-9]+ - ', '')
  WHERE  REGEXP_LIKE(vehicle_type, '^[0-9]+ - ');
  v_rows := SQL%ROWCOUNT;
  INSERT INTO stg_clean_log (step_no, step_name, rows_changed)
  VALUES (6, 'Vehicle type code prefix removed', v_rows);
END;
/

-- Step 7: merge MAKE spelling variants (punctuation, LANDROVER/LAND ROVER)
DECLARE
  v_rows NUMBER;
BEGIN
  UPDATE stg_traffic_clean
  SET    make = CASE
                  WHEN UPPER(REGEXP_REPLACE(make, '[^A-Za-z0-9 ]', '')) = 'LANDROVER' THEN 'LAND ROVER'
                  ELSE UPPER(REGEXP_REPLACE(make, '[^A-Za-z0-9 ]', ''))
                END
  WHERE  make IS NOT NULL
  AND    make <> CASE
                  WHEN UPPER(REGEXP_REPLACE(make, '[^A-Za-z0-9 ]', '')) = 'LANDROVER' THEN 'LAND ROVER'
                  ELSE UPPER(REGEXP_REPLACE(make, '[^A-Za-z0-9 ]', ''))
                END;
  v_rows := SQL%ROWCOUNT;
  INSERT INTO stg_clean_log (step_no, step_name, rows_changed)
  VALUES (7, 'Make spelling variants merged (punctuation, LANDROVER)', v_rows);
END;
/

-- Step 8: merge MODEL spelling variants: RAV 4 / RAV4, CR-V / CRV, F-250 / F250
DECLARE
  v_rows NUMBER;
BEGIN
  UPDATE stg_traffic_clean
  SET    model = UPPER(REGEXP_REPLACE(model, '[ -]', ''))
  WHERE  model IS NOT NULL
  AND    model <> UPPER(REGEXP_REPLACE(model, '[ -]', ''));
  v_rows := SQL%ROWCOUNT;
  INSERT INTO stg_clean_log (step_no, step_name, rows_changed)
  VALUES (8, 'Model spelling variants merged (spaces and hyphens removed)', v_rows);
END;
/

-- Step 9: one wording per charge code: keep the most frequent description
DECLARE
  v_rows NUMBER;
BEGIN
  MERGE INTO stg_traffic_clean c
  USING (SELECT charge_code, description
         FROM  (SELECT charge_code, description,
                       ROW_NUMBER() OVER (PARTITION BY charge_code
                                          ORDER BY COUNT(*) DESC, description) AS rn
                FROM   stg_traffic_clean
                GROUP  BY charge_code, description)
         WHERE rn = 1) m
  ON (c.charge_code = m.charge_code)
  WHEN MATCHED THEN UPDATE SET c.description = m.description
  WHERE c.description <> m.description;
  v_rows := SQL%ROWCOUNT;
  INSERT INTO stg_clean_log (step_no, step_name, rows_changed)
  VALUES (9, 'Charge description variants merged to the most frequent wording', v_rows);
END;
/

-- Step 10: remove duplicate tickets: same stop (seqid) and same charge.
-- Keep the first row of the raw file. This also removes the exact duplicates.
DECLARE
  v_rows NUMBER;
BEGIN
  DELETE FROM stg_traffic_clean c
  WHERE  c.load_row_no NOT IN (SELECT MIN(load_row_no)
                               FROM   stg_traffic_clean
                               GROUP  BY seqid, charge_code);
  v_rows := SQL%ROWCOUNT;
  INSERT INTO stg_clean_log (step_no, step_name, rows_changed)
  VALUES (10, 'Duplicate tickets removed (same stop seqid and same charge)', v_rows);
END;
/

COMMIT;

COLUMN step_name FORMAT A70
SELECT step_no, step_name, rows_changed FROM stg_clean_log ORDER BY step_no;

-- Rows before and after cleaning
SELECT (SELECT COUNT(*) FROM stg_traffic_raw)   AS raw_rows,
       (SELECT COUNT(*) FROM stg_traffic_clean) AS clean_rows
FROM dual;

-- Distinct values after cleaning
SELECT COUNT(DISTINCT seqid)       AS stops,
       COUNT(DISTINCT charge_code) AS charges,
       COUNT(DISTINCT subagency)   AS units,
       COUNT(DISTINCT make)        AS makes,
       COUNT(DISTINCT model)       AS models
FROM   stg_traffic_clean;

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
