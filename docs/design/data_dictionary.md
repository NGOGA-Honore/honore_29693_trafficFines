# Data dictionary: Phase IV (final Oracle design)

NGOGA Honore, ID 29693, group wed. Project: TrafficFineTrack. Course: INSY 8311.

This file extends the Phase II data dictionary. It adds the Oracle data types, the constraints, the reason for each table and column, the foreign-key decision table, the indexes and the views. The final ERD is `erd.png`. Its source is `erd.dot` (Graphviz: `dot -Tpng erd.dot -o erd.png`).

**Designed values.** The raw data (Montgomery County traffic violations, OpenML 42132) has no fines and no payments. The fine schedule (MINOR 10,000 / MODERATE 25,000 / SERIOUS 50,000 RWF), the severity of each charge, the fines and the payments are **designed and generated** by `07_load_tables.sql`. They are not official amounts.

## 1. Tables and why they exist

| Table | Purpose (real-world thing) | Key choice | Rows after load |
|---|---|---|---|
| AGENCY_UNIT | Police agency and district unit that makes stops | Surrogate `unit_id` (identity). Agency + unit is UNIQUE. | 7 |
| DRIVER | A driver record. The source has no driver identity, so one record is generated per vehicle. | Surrogate `driver_id` | 2,759 |
| VEHICLE | A vehicle, built from the distinct vehicle attributes and driver states | Surrogate `vehicle_id`. The source has no plate or VIN, so no natural key exists. | 2,759 |
| STOP | One roadside stop of one vehicle | Surrogate `stop_id`. The source stop id `source_seq_id` (UUID) is UNIQUE and traces each row back to the raw file. | 2,925 |
| VIOLATION_TYPE | A charge in the fine schedule | Natural key `charge_code`: short, stable, and already used by the police | 260 |
| VIOLATION | One charge recorded at one stop. It is the junction table that resolves STOP many-to-many VIOLATION_TYPE. | Surrogate `violation_id`. (stop_id, charge_code) is UNIQUE (duplicate-ticket rule). | 5,137 |
| FINE_STATUS | Lookup of fine states (Issued, Partly paid, Paid, Overdue) | Natural code `status_code` | 4 |
| PAYMENT_CHANNEL | Lookup of ways to pay (mobile money, card, bank, cash) | Natural code `channel_code` | 4 |
| SYSTEM_PARAMETER | Business rules that may change (due days, late fee, thresholds, fine schedule) | Natural key `param_name` | 8 |
| FINE | The money owed for one cited violation (designed) | Surrogate `fine_id`. `violation_id` is UNIQUE: one fine per violation at most. | 1,787 |
| PAYMENT | One payment against a fine (simulated) | Surrogate `payment_id`. `reference_no` is UNIQUE (receipt number). | 1,595 |
| AUDIT_LOG | Every attempt to change protected tables (Phase VI) | Surrogate `audit_id`. No foreign key on purpose, so audit rows survive deletes. | 0 after Phase IV |

Row counts are from the load on the test database. Check them against `outputs/07_load_tables.txt` from your own PC.

Surrogate keys (identity columns) are used where the source has no stable identifier, or where the natural value is long (the 36-character UUID). Natural keys are kept for short codes that people already use (charge codes, status and channel codes, parameter names).

## 2. Third Normal Form

* **1NF**: every column holds one value. The repeating group of charges per stop was moved into VIOLATION (one row per stop and charge). `geolocation` was dropped because latitude and longitude already hold its two values.
* **2NF**: in the (stop, charge) table, the stop details depend only on the stop, so they moved to STOP. The description and article depend only on the charge, so they moved to VIOLATION_TYPE. Only `violation_kind` and `contributed_flag` depend on the whole key and stay in VIOLATION.
* **3NF**: no non-key column depends on another non-key column. The unit name depends on the unit, not on the stop, so it moved to AGENCY_UNIT. The vehicle make, model and year depend on the vehicle, so they moved to VEHICLE. The status name depends on the status code, so it moved to FINE_STATUS. The channel name moved to PAYMENT_CHANNEL. The fine amount is copied from VIOLATION_TYPE when the fine is issued. This is on purpose: it records the price **at the time of issue**, so a later change to the schedule does not change old fines. It is a historical fact, not a transitive dependency.
* `FINE.amount_paid` is a running total of PAYMENT. It is kept by `prc_record_payment` and checked by `10_validation.sql` ("fine total <> sum of payments" must be 0). It lets the overpayment check read one row instead of summing PAYMENT, which also avoids the mutating-table error in Phase VI triggers.

## 3. Columns (data type, NULL, constraint, why)

### AGENCY_UNIT
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| unit_id | NUMBER(6) | No | PK pk_agency_unit (identity) | Short generated id. 6 digits are far more than the number of units. |
| agency_name | VARCHAR2(10) | No | NOT NULL, UQ uq_agency_unit_agency_unit (with unit_name) | Agency code from the source (MCP). |
| unit_name | VARCHAR2(60) | No | NOT NULL, part of the same UNIQUE | District or unit. The longest value is 47 characters. The same unit must not appear twice. |

### DRIVER
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| driver_id | NUMBER(8) | No | PK pk_driver (identity) | Generated id. |
| driver_state | VARCHAR2(2) | Yes | CK ck_driver_driver_state: 2 capital letters | State of residence. A state code is always 2 letters. |
| license_state | VARCHAR2(2) | Yes | CK ck_driver_license_state | State that issued the licence. |
| created_at | DATE | No | DEFAULT SYSDATE, NOT NULL | When the record was created, filled in automatically. |

### VEHICLE
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| vehicle_id | NUMBER(8) | No | PK pk_vehicle (identity) | Generated id. |
| driver_id | NUMBER(8) | No | FK fk_vehicle_driver, NOT NULL | Every vehicle belongs to one driver record. |
| reg_state | VARCHAR2(2) | Yes | none | Registration state. |
| vehicle_type | VARCHAR2(30) | Yes | none | For example Automobile (the code prefix "02 - " was removed in cleaning). |
| model_year | NUMBER(4) | Yes | CK ck_vehicle_model_year: 1950 to 2027 | Year 0 or 2104 is impossible. Such values were set to NULL in cleaning. |
| make | VARCHAR2(20) | Yes | function-based index on UPPER(make) | Spelling variants were merged in cleaning. |
| model | VARCHAR2(20) | Yes | none | Spaces and hyphens were removed (RAV 4 and RAV4 become RAV4). |
| color | VARCHAR2(15) | Yes | none | Colour. 35 rows have none in the source. |

### STOP
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| stop_id | NUMBER(8) | No | PK pk_stop (identity) | Generated id. |
| source_seq_id | VARCHAR2(36) | No | UQ uq_stop_source_seq_id | The SeqID UUID from the source. Unique: one row per real stop, and every row can be traced back to the raw data. |
| vehicle_id | NUMBER(8) | No | FK fk_stop_vehicle | The stopped vehicle. |
| unit_id | NUMBER(6) | Yes | FK fk_stop_agency_unit ON DELETE SET NULL | Optional, so a closed unit does not erase its stops. |
| stop_date | DATE | No | NOT NULL | Converted from MM/DD/YYYY text. |
| stop_time | VARCHAR2(5) | No | CK ck_stop_stop_time: HH:MI from 00:00 to 23:59 | Time of day. It is kept as text because Oracle has no time-only type. |
| location_text | VARCHAR2(60) | Yes | none | Place, as written by the officer. |
| latitude | NUMBER(9,6) | Yes | CK ck_stop_latitude: -90 to 90 | 0/0 means "no position" and was set to NULL (251 rows). |
| longitude | NUMBER(9,6) | Yes | CK ck_stop_longitude: -180 to 180 | As above. |
| accident_flag | CHAR(1) | No | DEFAULT 'N', CK Y/N | Yes/No text in the source, now Y/N. |
| fatal_flag | CHAR(1) | No | DEFAULT 'N', CK Y/N | Same. |

### VIOLATION_TYPE
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| charge_code | VARCHAR2(15) | No | PK pk_violation_type | Natural key, for example 21-801.1. |
| description | VARCHAR2(120) | No | NOT NULL | The most frequent wording of the code was kept (876 rows merged). |
| article | VARCHAR2(30) | Yes | none | Law article. It is empty for ESERO equipment codes. |
| severity | VARCHAR2(10) | No | DEFAULT 'MINOR', CK MINOR/MODERATE/SERIOUS | Designed classification (keywords in the description, see 07_load_tables.sql). |
| base_fine | NUMBER(10,2) | No | CK ck_violation_type_base_fine > 0 | Designed amount in RWF. A fine can never be zero or negative. |

### VIOLATION
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| violation_id | NUMBER(8) | No | PK pk_violation (identity) | Generated id. |
| stop_id | NUMBER(8) | No | FK fk_violation_stop ON DELETE CASCADE, part of UQ | A violation cannot exist without its stop. |
| charge_code | VARCHAR2(15) | No | FK fk_violation_violation_type, part of UQ | The charge recorded. |
| violation_kind | VARCHAR2(10) | No | CK WARNING/CITATION/ESERO/SERO | Outcome. Only a CITATION becomes a fine. |
| contributed_flag | CHAR(1) | No | DEFAULT 'N', CK Y/N | Whether the violation contributed to an accident. |

UNIQUE uq_violation_stop_charge (stop_id, charge_code): the duplicate-ticket rule. The same charge cannot be written twice at the same stop.

### FINE_STATUS and PAYMENT_CHANNEL
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| status_code | VARCHAR2(10) | No | PK pk_fine_status | ISSUED, PARTPAID, PAID, OVERDUE. |
| status_name | VARCHAR2(30) | No | UQ uq_fine_status_status_name | Name shown on screens. Two statuses cannot share one name. |
| is_closed | CHAR(1) | No | DEFAULT 'N', CK Y/N | PAID is closed: no more payments. |
| channel_code | VARCHAR2(10) | No | PK pk_payment_channel | MOMO, CARD, BANK, CASH. |
| channel_name | VARCHAR2(40) | No | UQ uq_payment_channel_channel_name | Name shown on receipts. |
| is_active | CHAR(1) | No | DEFAULT 'Y', CK Y/N | A closed channel (CASH, designed) cannot take new payments. |

### SYSTEM_PARAMETER
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| param_name | VARCHAR2(30) | No | PK pk_system_parameter | due_days, late_fee, repeat_threshold, repeat_window_months, data_as_of_date, fine_minor, fine_moderate, fine_serious. |
| param_value | VARCHAR2(50) | No | NOT NULL | Stored as text so one table can hold numbers and dates. PL/SQL converts it. |
| description | VARCHAR2(200) | No | NOT NULL | What the rule controls, and whether it is designed. |

### FINE
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| fine_id | NUMBER(8) | No | PK pk_fine (identity) | Generated id. |
| violation_id | NUMBER(8) | No | FK fk_fine_violation, UQ uq_fine_violation_id | One fine per cited violation at most. |
| status_code | VARCHAR2(10) | No | FK fk_fine_fine_status, DEFAULT 'ISSUED' | A new fine starts as Issued. |
| amount | NUMBER(10,2) | No | CK ck_fine_amount > 0 | Base amount, copied from the schedule at issue time. |
| surcharge_amount | NUMBER(10,2) | No | DEFAULT 0, CK >= 0 | Late fee, added once when the fine is overdue. |
| amount_paid | NUMBER(10,2) | No | DEFAULT 0, CK ck_fine_amount_paid: 0 to amount + surcharge | The database itself refuses an overpayment. |
| issue_date | DATE | No | NOT NULL | Date of the stop. |
| due_date | DATE | No | CK ck_fine_due_date >= issue_date | issue_date + due_days (30, designed). |

### PAYMENT
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| payment_id | NUMBER(8) | No | PK pk_payment (identity) | Generated id. |
| fine_id | NUMBER(8) | No | FK fk_payment_fine (NO ACTION) | The fine being paid. |
| channel_code | VARCHAR2(10) | No | FK fk_payment_payment_channel | How it was paid. |
| amount | NUMBER(10,2) | No | CK ck_payment_amount > 0 | A payment of zero or less makes no sense. |
| payment_date | DATE | No | DEFAULT SYSDATE | When the money was received. |
| reference_no | VARCHAR2(30) | Yes | UQ uq_payment_reference_no | Receipt number PAY-000001. A receipt number is never used twice. |

### AUDIT_LOG
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| audit_id | NUMBER(10) | No | PK pk_audit_log (identity) | The log can grow large, so the id has 10 digits. |
| table_name | VARCHAR2(30) | No | NOT NULL | Table the attempt was made on. |
| operation | VARCHAR2(10) | No | CK INSERT/UPDATE/DELETE | Kind of change. |
| result | VARCHAR2(10) | No | CK ALLOWED/DENIED | Outcome of the Phase VI rule. |
| record_id | VARCHAR2(40) | Yes | none | Id of the changed row (row-level entries). |
| old_value / new_value | VARCHAR2(400) | Yes | none | Values before and after. |
| message | VARCHAR2(300) | Yes | none | Reason, for example "weekday". |
| db_user | VARCHAR2(128) | No | DEFAULT USER | Who tried. |
| os_user | VARCHAR2(128) | Yes | none | Windows user of the session. |
| changed_at | TIMESTAMP | No | DEFAULT SYSTIMESTAMP | When. |

## 4. Referential actions in Oracle

| Rule | Oracle support | What happens when the parent changes | When and why to apply it |
|---|---|---|---|
| ON DELETE CASCADE | Supported | Deleting the parent also deletes all its child rows | When a child has no meaning without its parent, for example the lines of a document. Use it carefully: one delete can remove many rows. |
| ON DELETE SET NULL | Supported (FK column must be nullable) | The parent is deleted, and the children stay but their foreign key becomes NULL | When the link is optional information and the child must stay on record without it. |
| NO ACTION / RESTRICT | NO ACTION is Oracle's default (no clause written). The RESTRICT keyword is not supported in Oracle. It exists in MySQL and PostgreSQL. | The delete of a parent that still has children is refused with ORA-02292 | When the children are history or evidence that must never be lost. Children must be handled on purpose first. |
| ON UPDATE CASCADE | Not supported in Oracle (it is available in MySQL, PostgreSQL and SQL Server) | Oracle has no automatic update. Changing a referenced key is refused while children exist. | Not available. See "Key updates" below. |

### Foreign-key decision table

| Foreign key name | Child table | Parent table | Rule chosen | Why this rule |
|---|---|---|---|---|
| fk_violation_stop | VIOLATION | STOP | ON DELETE CASCADE | A violation cannot exist without its stop. If a stop is entered by mistake and removed, its charges go with it. A violation that already has a fine is still protected by fk_fine_violation. |
| fk_stop_agency_unit | STOP | AGENCY_UNIT | ON DELETE SET NULL | If a unit is closed or merged, its stops stay on record without a unit. |
| fk_vehicle_driver | VEHICLE | DRIVER | NO ACTION | A driver who still has vehicles cannot disappear. |
| fk_stop_vehicle | STOP | VEHICLE | NO ACTION | Stops are evidence and must keep their vehicle. |
| fk_violation_violation_type | VIOLATION | VIOLATION_TYPE | NO ACTION | A charge that is in use cannot be removed from the schedule. |
| fk_fine_violation | FINE | VIOLATION | NO ACTION | A fined violation cannot be deleted. This protects the money trail. |
| fk_fine_fine_status | FINE | FINE_STATUS | NO ACTION | A status in use cannot be removed. |
| fk_payment_fine | PAYMENT | FINE | NO ACTION | Payment history must never be lost. |
| fk_payment_payment_channel | PAYMENT | PAYMENT_CHANNEL | NO ACTION | A channel with payments is closed with is_active = 'N', never deleted. |

All three rules are demonstrated in `database/tests/09_cascade_tests.sql`. CASCADE deletes the violations of a stop. SET NULL keeps the stops of a deleted unit with unit_id NULL. NO ACTION refuses the delete with ORA-02292.

### Key updates without ON UPDATE CASCADE

Oracle cannot cascade a key change. So my design avoids key changes: every table that other tables point to has a surrogate identity key that never changes and has no meaning. If a natural code must change (for example a charge code that is renamed), the safe way is: (1) insert the new parent row, (2) UPDATE the children to point to the new code, (3) delete the old parent row, all in one transaction inside a PL/SQL procedure, so a failure rolls everything back. A trigger could do the same, but explicit code is easier to test and to audit.

## 5. Indexes (all in tablespace TRAFFIC_IDX)

| Index | Columns | Why (one line) |
|---|---|---|
| idx_vehicle_driver_id | VEHICLE(driver_id) | FK: join vehicle to driver, and a fast child check when a driver is deleted |
| idx_stop_vehicle_id | STOP(vehicle_id) | FK: all stops of one vehicle (repeat-offender rule) |
| idx_stop_unit_id | STOP(unit_id) | FK: ON DELETE SET NULL would otherwise scan and lock STOP |
| uq_violation_stop_charge (unique) | VIOLATION(stop_id, charge_code) | Duplicate-ticket rule. Its leading column also indexes FK stop_id for the CASCADE |
| idx_violation_charge_code | VIOLATION(charge_code) | FK: join to the schedule, totals per charge |
| uq_fine_violation_id (unique) | FINE(violation_id) | One fine per violation. Also indexes the FK |
| idx_fine_status_due_date (**composite**) | FINE(status_code, due_date) | "Unpaid fines past their due date" (surcharge job). Also indexes FK status_code |
| idx_payment_fine_id | PAYMENT(fine_id) | FK: payments of one fine |
| idx_payment_channel_code | PAYMENT(channel_code) | FK: totals per channel |
| idx_stop_stop_date | STOP(stop_date) | Daily reports and date ranges |
| idx_payment_payment_date | PAYMENT(payment_date) | Daily cash report, running totals |
| idx_vehicle_upper_make (**function-based**) | VEHICLE(UPPER(make)) | Search by make in any letter case |
| idx_audit_log_table_time | AUDIT_LOG(table_name, changed_at) | Phase VI audit queries |

Execution plan before and after: `queries/q05_explain_plan.sql`. Without idx_stop_stop_date the query does a TABLE ACCESS FULL on STOP. With the index it does an INDEX RANGE SCAN.

## 6. Views

| View | Kind | What it is for |
|---|---|---|
| vw_fine_details | Reporting (joins 7 tables) | One readable line per fine: status, stop, unit, charge, severity, vehicle, amounts, balance |
| vw_fine_summary_by_severity | Summary (GROUP BY) | Number of fines and money due, paid and outstanding per severity and status |
| vw_daily_unit_activity | Summary (GROUP BY) | Stops, violations and citations per day and unit |
| vw_open_fines | Protected, **WITH READ ONLY** | What the clerk may see about unpaid fines. No DML is possible through it (ORA-42399). I chose READ ONLY because the clerk must change fines only through the PL/SQL package. |
| vw_active_channels | Protected, **WITH CHECK OPTION** | Maintenance of active payment channels. An update that would hide the row (is_active = 'N') is refused (ORA-01402). |

## 7. Data cleaning (06_clean.sql), rows changed per step

| Step | Cleaning | Rows changed (test run) |
|---|---|---|
| 1 | TRIM spaces | 0 (the file had no extra spaces) |
| 2 | Convert date, time, latitude, longitude and year from text | 5,152 |
| 3 | Coordinates 0/0 set to NULL | 251 |
| 4 | Vehicle year 0 or outside 1950 to 2027 set to NULL | 18 |
| 5 | Yes/No and True/False flags to Y/N, outcome in capitals | 5,152 |
| 6 | Vehicle type code prefix removed | 5,152 |
| 7 | Make spelling variants merged | 7 |
| 8 | Model spelling variants merged | 364 |
| 9 | Charge description variants merged to the most frequent wording | 876 |
| 10 | Duplicate tickets removed (same seqid and same charge) | 15 |

There are 5,152 raw rows and 5,137 clean rows. The difference is the 15 duplicate tickets of step 10, which include the 3 exact duplicate rows found in Phase II.
