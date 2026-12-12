-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : 07_load_tables.sql
-- Purpose    : Move the cleaned rows into the 12 tables, parent tables
--              first, so every foreign key finds its parent.
--              DESIGNED values (not in the source, labelled as designed):
--                * fine schedule MINOR 10,000 / MODERATE 25,000 /
--                  SERIOUS 50,000 RWF and the severity rule per charge
--                * fines (one per CITATION) and simulated payments,
--                  generated with a fixed rule (ORA_HASH) so every run
--                  gives the same result.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON
SHOW CON_NAME

-- ---------- 1. Reference tables (designed values) ----------
INSERT INTO fine_status (status_code, status_name, is_closed) VALUES ('ISSUED',   'Issued',      'N');
INSERT INTO fine_status (status_code, status_name, is_closed) VALUES ('PARTPAID', 'Partly paid', 'N');
INSERT INTO fine_status (status_code, status_name, is_closed) VALUES ('PAID',     'Paid',        'Y');
INSERT INTO fine_status (status_code, status_name, is_closed) VALUES ('OVERDUE',  'Overdue',     'N');

INSERT INTO payment_channel (channel_code, channel_name, is_active) VALUES ('MOMO', 'Mobile money',  'Y');
INSERT INTO payment_channel (channel_code, channel_name, is_active) VALUES ('CARD', 'Bank card',     'Y');
INSERT INTO payment_channel (channel_code, channel_name, is_active) VALUES ('BANK', 'Bank deposit',  'Y');
INSERT INTO payment_channel (channel_code, channel_name, is_active) VALUES ('CASH', 'Cash at office','N');

INSERT INTO system_parameter VALUES ('due_days',             '30',         'Days to pay a fine before it is overdue (designed, from Phase 0)');
INSERT INTO system_parameter VALUES ('late_fee',             '10000',      'Late surcharge in RWF added once to an overdue fine (designed)');
INSERT INTO system_parameter VALUES ('repeat_threshold',     '3',          'Citations in the window that make a repeat offender (designed)');
INSERT INTO system_parameter VALUES ('repeat_window_months', '12',         'Window in months for the repeat-offender rule (designed)');
INSERT INTO system_parameter VALUES ('data_as_of_date',      '2019-10-06', 'Business date of the loaded data, YYYY-MM-DD (designed)');
INSERT INTO system_parameter VALUES ('fine_minor',           '10000',      'Base fine in RWF for a MINOR charge (designed, not official)');
INSERT INTO system_parameter VALUES ('fine_moderate',        '25000',      'Base fine in RWF for a MODERATE charge (designed, not official)');
INSERT INTO system_parameter VALUES ('fine_serious',         '50000',      'Base fine in RWF for a SERIOUS charge (designed, not official)');

-- ---------- 2. AGENCY_UNIT (from the raw data) ----------
INSERT INTO agency_unit (agency_name, unit_name)
SELECT DISTINCT agency, subagency
FROM   stg_traffic_clean
WHERE  subagency IS NOT NULL;

-- ---------- 3. VIOLATION_TYPE (raw data + designed severity and fine) ----------
INSERT INTO violation_type (charge_code, description, article, severity, base_fine)
SELECT charge_code, description, article, severity,
       CASE severity WHEN 'SERIOUS'  THEN 50000
                     WHEN 'MODERATE' THEN 25000
                     ELSE 10000 END
FROM  (SELECT charge_code,
              MAX(description) AS description,
              MAX(article)     AS article,
              CASE
                WHEN REGEXP_LIKE(MAX(description),
                     'ALCOHOL|IMPAIRED|INFLUENCE|RECKLESS|NEGLIGENT|SUSP|REVOKED|ACCIDENT|SCHOOL|UNINSURED|WITHOUT REQUIRED LICENSE|FRAUD|DISOBEYING|INTERLOCK')
                  THEN 'SERIOUS'
                WHEN REGEXP_LIKE(MAX(description),
                     'SPEED|EXCEED|RED SIGNAL|RED TRAFFIC|RED ARROW|STOP SIGN|STOP AT|YIELD|HANDHELD|TELEPHONE|TEXT|SEAT ?BELT|CHILD|LANE|FOLLOWING|WRONG WAY|TRAFFIC CONTROL|PEDESTRIAN')
                  THEN 'MODERATE'
                ELSE 'MINOR'
              END AS severity
       FROM   stg_traffic_clean
       GROUP  BY charge_code);

-- ---------- 4. DRIVER and VEHICLE ----------
-- The source has no vehicle or driver id. A vehicle = one distinct set of
-- vehicle attributes + driver states; one generated driver per vehicle.
CREATE TABLE stg_vehicle_map TABLESPACE traffic_data AS
SELECT ROW_NUMBER() OVER (ORDER BY vehicle_key) AS rn, k.*
FROM  (SELECT DISTINCT
              reg_state || '|' || vehicle_type || '|' || model_year || '|' || make || '|' ||
              model || '|' || color || '|' || driver_state || '|' || license_state AS vehicle_key,
              reg_state, vehicle_type, model_year, make, model, color,
              driver_state, license_state
       FROM   stg_traffic_clean) k;

INSERT INTO driver (driver_id, driver_state, license_state)
SELECT rn,
       CASE WHEN REGEXP_LIKE(driver_state,  '^[A-Z]{2}$') THEN driver_state  END,
       CASE WHEN REGEXP_LIKE(license_state, '^[A-Z]{2}$') THEN license_state END
FROM   stg_vehicle_map;

INSERT INTO vehicle (vehicle_id, driver_id, reg_state, vehicle_type, model_year, make, model, color)
SELECT rn, rn, reg_state, vehicle_type, model_year, make, model, color
FROM   stg_vehicle_map;

-- Identity columns continue after the loaded ids
ALTER TABLE driver  MODIFY driver_id  GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE vehicle MODIFY vehicle_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);

-- ---------- 5. STOP (one row per seqid) ----------
INSERT INTO stop (source_seq_id, vehicle_id, unit_id, stop_date, stop_time,
                  location_text, latitude, longitude, accident_flag, fatal_flag)
SELECT c.seqid, m.rn, au.unit_id, c.stop_date, c.stop_time,
       c.location, c.latitude, c.longitude, c.accident, c.fatal
FROM  (SELECT seqid, agency, subagency, stop_date, stop_time, location, latitude,
              longitude, accident, fatal,
              reg_state || '|' || vehicle_type || '|' || model_year || '|' || make || '|' ||
              model || '|' || color || '|' || driver_state || '|' || license_state AS vehicle_key,
              ROW_NUMBER() OVER (PARTITION BY seqid ORDER BY load_row_no) AS rn
       FROM   stg_traffic_clean) c
JOIN   stg_vehicle_map m ON m.vehicle_key = c.vehicle_key
LEFT JOIN agency_unit au ON au.agency_name = c.agency AND au.unit_name = c.subagency
WHERE  c.rn = 1
ORDER  BY c.stop_date, c.stop_time;

-- ---------- 6. VIOLATION (junction STOP - VIOLATION_TYPE) ----------
INSERT INTO violation (stop_id, charge_code, violation_kind, contributed_flag)
SELECT s.stop_id, c.charge_code, c.violation_kind, c.contributed
FROM   stg_traffic_clean c
JOIN   stop s ON s.source_seq_id = c.seqid
ORDER  BY c.load_row_no;

-- ---------- 7. FINE: one per CITATION (designed rule) ----------
INSERT INTO fine (violation_id, status_code, amount, surcharge_amount, amount_paid,
                  issue_date, due_date)
SELECT v.violation_id, 'ISSUED', vt.base_fine, 0, 0,
       s.stop_date, s.stop_date + 30
FROM   violation v
JOIN   violation_type vt ON vt.charge_code = v.charge_code
JOIN   stop s            ON s.stop_id      = v.stop_id
WHERE  v.violation_kind = 'CITATION'
ORDER  BY v.violation_id;

-- ---------- 8. PAYMENT: simulated payments (designed rule) ----------
-- bucket = ORA_HASH(fine_id, 99):  0-54 paid in full (1 payment),
-- 55-64 paid in full in 2 parts, 65-79 part paid (40%), 80-99 nothing paid.
-- Payment dates are inside the 30-day window and not after the as-of date.
INSERT INTO payment (fine_id, channel_code, amount, payment_date)
SELECT f.fine_id,
       CASE MOD(ORA_HASH(f.fine_id || 'ch' || n.part), 3)
            WHEN 0 THEN 'MOMO' WHEN 1 THEN 'CARD' ELSE 'BANK' END,
       CASE
         WHEN ORA_HASH(f.fine_id, 99) < 55 THEN f.amount
         WHEN ORA_HASH(f.fine_id, 99) < 65 THEN f.amount / 2
         ELSE ROUND(f.amount * 0.4)
       END,
       LEAST(f.issue_date + n.part * (MOD(ORA_HASH(f.fine_id || 'd'), 12) + 1),
             DATE '2019-10-06')
FROM   fine f
CROSS JOIN (SELECT LEVEL AS part FROM dual CONNECT BY LEVEL <= 2) n
WHERE  ORA_HASH(f.fine_id, 99) < 80
AND   (n.part = 1 OR ORA_HASH(f.fine_id, 99) BETWEEN 55 AND 64)
ORDER  BY f.fine_id, n.part;

UPDATE payment SET reference_no = 'PAY-' || LPAD(payment_id, 6, '0');

-- Running total on FINE, then status and late surcharge on 2019-10-06
UPDATE fine f
SET    amount_paid = (SELECT NVL(SUM(p.amount), 0) FROM payment p WHERE p.fine_id = f.fine_id);

UPDATE fine
SET    status_code      = CASE
                            WHEN amount_paid >= amount THEN 'PAID'
                            WHEN due_date < DATE '2019-10-06' THEN 'OVERDUE'
                            WHEN amount_paid > 0 THEN 'PARTPAID'
                            ELSE 'ISSUED'
                          END,
       surcharge_amount = CASE
                            WHEN amount_paid < amount AND due_date < DATE '2019-10-06'
                            THEN 10000 ELSE 0
                          END;

COMMIT;

DROP TABLE stg_vehicle_map PURGE;

-- ---------- Row counts ----------
COLUMN table_name FORMAT A18
SELECT 'AGENCY_UNIT' AS table_name, COUNT(*) AS row_count FROM agency_unit UNION ALL
SELECT 'DRIVER',           COUNT(*) FROM driver           UNION ALL
SELECT 'VEHICLE',          COUNT(*) FROM vehicle          UNION ALL
SELECT 'STOP',             COUNT(*) FROM stop             UNION ALL
SELECT 'VIOLATION_TYPE',   COUNT(*) FROM violation_type   UNION ALL
SELECT 'VIOLATION',        COUNT(*) FROM violation        UNION ALL
SELECT 'FINE_STATUS',      COUNT(*) FROM fine_status      UNION ALL
SELECT 'PAYMENT_CHANNEL',  COUNT(*) FROM payment_channel  UNION ALL
SELECT 'SYSTEM_PARAMETER', COUNT(*) FROM system_parameter UNION ALL
SELECT 'FINE',             COUNT(*) FROM fine             UNION ALL
SELECT 'PAYMENT',          COUNT(*) FROM payment          UNION ALL
SELECT 'AUDIT_LOG',        COUNT(*) FROM audit_log;

SELECT status_code, COUNT(*) AS fines FROM fine GROUP BY status_code ORDER BY status_code;
SELECT severity, COUNT(*) AS charges FROM violation_type GROUP BY severity ORDER BY severity;

-- Gather optimizer statistics so execution plans use real row counts
EXEC DBMS_STATS.GATHER_SCHEMA_STATS(USER)

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
