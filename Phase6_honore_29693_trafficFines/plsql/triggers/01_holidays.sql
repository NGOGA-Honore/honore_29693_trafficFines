-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase VI   : 01_holidays.sql
-- Purpose    : HOLIDAYS table and the Rwanda public holidays of December
--              2026 and 2027. Source (read on 2026-12-09):
--              https://www.officeholidays.com/countries/rwanda/2026 and /2027
--              Eid dates depend on the moon and may move: check before use.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE TABLE holidays (
  holiday_date  DATE          CONSTRAINT nn_holidays_holiday_date NOT NULL,
  holiday_name  VARCHAR2(80)  CONSTRAINT nn_holidays_holiday_name NOT NULL,
  created_by    VARCHAR2(128) DEFAULT USER CONSTRAINT nn_holidays_created_by NOT NULL,
  CONSTRAINT pk_holidays PRIMARY KEY (holiday_date) USING INDEX TABLESPACE traffic_idx,
  -- a holiday is a whole day: no time part allowed
  CONSTRAINT ck_holidays_holiday_date CHECK (holiday_date = TRUNC(holiday_date))
) TABLESPACE traffic_data;

INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2026-12-25', 'Christmas Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2026-12-26', 'Boxing Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-01-01', 'New Year''s Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-01-02', 'New Year (holiday by Presidential Order)');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-02-01', 'Heroes'' Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-03-09', 'Eid ul-Fitr (date depends on the moon)');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-03-26', 'Good Friday');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-03-29', 'Easter Monday');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-04-07', 'Genocide against the Tutsi Memorial Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-05-01', 'Labour Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-05-16', 'Eid al-Adha (date depends on the moon)');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-07-01', 'Independence Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-07-04', 'Liberation Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-07-05', 'Liberation Day (in lieu)');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-08-06', 'Umuganura Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-08-15', 'Assumption Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-08-16', 'Assumption Day (in lieu)');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-12-25', 'Christmas Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-12-26', 'Boxing Day');
COMMIT;

SELECT TO_CHAR(holiday_date, 'YYYY-MM-DD DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS holiday, holiday_name
FROM   holidays ORDER BY holiday_date;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
