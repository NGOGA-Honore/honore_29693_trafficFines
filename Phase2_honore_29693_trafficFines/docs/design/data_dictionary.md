# Data Dictionary (Phase II logical design)

Student: NGOGA Honore, ID 29693 · Project: TrafficFineTrack · Course: INSY 8311

This dictionary lists every column of the logical model. Oracle data types and sizes are left out on purpose; they are added in Phase IV. **Key**: PK = primary key, FK = foreign key. **Required** = the column must have a value. **Unique** = no two rows may share the value.

The model has 12 tables. Six come from the raw dataset (AGENCY_UNIT, DRIVER, VEHICLE, STOP, VIOLATION_TYPE, VIOLATION). The other six (FINE_STATUS, FINE, PAYMENT_CHANNEL, PAYMENT, SYSTEM_PARAMETER, AUDIT_LOG) carry the business rules and are filled by my PL/SQL, because the dataset has no fines or payments.

## Relationships and cardinality

| Parent (one side) | Child (many side) | Cardinality and optionality |
|---|---|---|
| DRIVER | VEHICLE | One driver record has one or more vehicles; a vehicle belongs to exactly one driver record. |
| VEHICLE | STOP | A vehicle has zero or more stops; a stop is of exactly one vehicle. |
| AGENCY_UNIT | STOP | A unit makes zero or more stops; a stop has zero or one unit (optional). |
| STOP | VIOLATION | A stop has one or more violations; a violation belongs to exactly one stop. |
| VIOLATION_TYPE | VIOLATION | A charge is used by zero or more violations; a violation has exactly one charge. Together with the row above this resolves the many-to-many link between STOP and VIOLATION_TYPE. |
| VIOLATION | FINE | A violation has zero or one fine (only citations are fined); a fine belongs to exactly one violation. |
| FINE_STATUS | FINE | A status describes zero or more fines; a fine has exactly one status. |
| FINE | PAYMENT | A fine has zero or more payments (partial payments are allowed); a payment is against exactly one fine. |
| PAYMENT_CHANNEL | PAYMENT | A channel is used by zero or more payments; a payment has exactly one channel. |

SYSTEM_PARAMETER and AUDIT_LOG have no foreign keys on purpose. SYSTEM_PARAMETER holds settings read by the PL/SQL code, and AUDIT_LOG must keep its rows even if the audited row is deleted.

## Tables and columns

### AGENCY_UNIT

Police agency and the unit (sub-agency) that issued the stop.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| `unit_id` | PK | Generated identifier of the unit. | Yes | Yes |
| `agency_name` |  | Name of the agency (source column Agency). | Yes | No |
| `unit_name` |  | Name of the unit or district inside the agency (source column SubAgency). Agency + unit is unique. | Yes | No |

Composite unique constraint: (`agency_name`, `unit_name`).

### DRIVER

A generated driver record. The source has no driver identity, only states.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| `driver_id` | PK | Generated identifier of the driver record. | Yes | Yes |
| `driver_state` |  | State of residence of the driver (source column Driver State). | No | No |
| `license_state` |  | State that issued the driving licence (source column DL State). | No | No |

### VEHICLE

A vehicle, built from the distinct combinations of vehicle attributes in the source.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| `vehicle_id` | PK | Generated identifier of the vehicle. | Yes | Yes |
| `driver_id` | FK | Driver record that the vehicle is linked to (generated link, not in the source). | Yes | No |
| `reg_state` |  | State where the vehicle is registered (source column State). | No | No |
| `vehicle_type` |  | Kind of vehicle, for example car or truck (source column VehicleType). | No | No |
| `model_year` |  | Year of manufacture (source column Year). | No | No |
| `make` |  | Manufacturer (source column Make). | No | No |
| `model` |  | Model name (source column Model). | No | No |
| `color` |  | Vehicle colour (source column Color). | No | No |

### STOP

One roadside stop of one vehicle at one date and time.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| `stop_id` | PK | Generated identifier of the stop. | Yes | Yes |
| `source_seq_id` |  | Identifier of the stop in the source file (SeqID, a UUID). The raw file repeats it on every charge row of the stop; here it is unique per stop and traces the stop back to the raw data. | Yes | Yes |
| `vehicle_id` | FK | Vehicle that was stopped. | Yes | No |
| `unit_id` | FK | Unit that made the stop. Optional because the source can leave it empty. | No | No |
| `stop_date` |  | Date of the stop (source column Date Of Stop). | Yes | No |
| `stop_time` |  | Time of day of the stop (source column Time Of Stop). | Yes | No |
| `location_text` |  | Place of the stop as text (source column Location). | No | No |
| `latitude` |  | Latitude in decimal degrees (source column Latitude). | No | No |
| `longitude` |  | Longitude in decimal degrees (source column Longitude). | No | No |
| `accident_flag` |  | Whether the stop involved an accident (source column Accident). | No | No |
| `fatal_flag` |  | Whether the stop involved a fatality (source column Fatal). | No | No |

### VIOLATION_TYPE

A charge in the fine schedule. Describes the offence, not one event.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| `charge_code` | PK | Code of the charge (source column Charge). Natural key. In the sample, 64 of 260 codes appear with more than one wording of the same offence (abbreviations, spacing); Phase IV keeps the most frequent wording, so each code stays unique. | Yes | Yes |
| `description` |  | Text description of the offence (source column Description). | Yes | No |
| `article` |  | Law article the charge falls under (source column Article). | No | No |
| `severity` |  | Severity class of the charge: minor, moderate or serious. Defined by me, not in the source. | Yes | No |
| `base_fine` |  | Fine amount for the charge. Defined by me as a design value, not an official amount. | Yes | No |

### VIOLATION

A charge recorded at a stop. It resolves the many-to-many link between STOP and VIOLATION_TYPE.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| `violation_id` | PK | Generated identifier of the violation. | Yes | Yes |
| `stop_id` | FK | Stop at which the charge was recorded. With charge_code it is unique (duplicate-ticket rule). | Yes | No |
| `charge_code` | FK | Charge recorded. | Yes | No |
| `violation_kind` |  | Outcome type: Warning, Citation or ESERO, a safety equipment repair order (source column Violation Type). Only a citation becomes a fine. | Yes | No |
| `contributed_flag` |  | Whether the violation contributed to an accident (source column Contributed To Accident). | No | No |

Composite unique constraint: (`stop_id`, `charge_code`). This is the duplicate-ticket rule.

### FINE_STATUS

Lookup of the states of a fine.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| `status_code` | PK | Short code of the status. | Yes | Yes |
| `status_name` |  | Issued, Partly paid, Paid or Overdue. | Yes | Yes |

### FINE

The amount owed for one cited violation. Generated by the PL/SQL rules.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| `fine_id` | PK | Generated identifier of the fine. | Yes | Yes |
| `violation_id` | FK | The citation the fine belongs to. Unique: at most one fine per violation. | Yes | Yes |
| `status_code` | FK | Current status of the fine. | Yes | No |
| `amount` |  | Base amount taken from the fine schedule when the fine is issued. | Yes | No |
| `surcharge_amount` |  | Late-payment surcharge added after the due date. Zero until the fine is late. | Yes | No |
| `issue_date` |  | Date the fine was issued. | Yes | No |
| `due_date` |  | Last date to pay without a surcharge: issue date plus the number of days in SYSTEM_PARAMETER. | Yes | No |
| `amount_paid` |  | Running total of payments received. Kept up to date by record_payment so a trigger can check overpayment without reading PAYMENT. | Yes | No |

### PAYMENT_CHANNEL

Lookup of the ways to pay.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| `channel_code` | PK | Short code of the channel. | Yes | Yes |
| `channel_name` |  | For example mobile money, card or cash. | Yes | Yes |

### PAYMENT

One payment against a fine. Simulated data, produced by the system's procedures.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| `payment_id` | PK | Generated identifier of the payment. | Yes | Yes |
| `fine_id` | FK | Fine that is being paid. | Yes | No |
| `channel_code` | FK | Channel used to pay. | Yes | No |
| `amount` |  | Amount paid. | Yes | No |
| `payment_date` |  | Date of the payment. | Yes | No |

### SYSTEM_PARAMETER

Configurable business rules. Not linked to other tables.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| `param_name` | PK | Name of the rule, for example due_days, late_fee, repeat_threshold, repeat_window_months. | Yes | Yes |
| `param_value` |  | Value of the rule. | Yes | No |
| `description` |  | What the rule controls. | Yes | No |

### AUDIT_LOG

History of changes to fines and payments. Not linked by foreign keys, so it survives deletes.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| `audit_id` | PK | Generated identifier of the log entry. | Yes | Yes |
| `table_name` |  | Table that changed. | Yes | No |
| `record_id` |  | Identifier of the changed row. | Yes | No |
| `action_type` |  | INSERT, UPDATE or DELETE (including blocked attempts). | Yes | No |
| `old_value` |  | Value before the change. Empty for an insert. | No | No |
| `new_value` |  | Value after the change. Empty for a delete. | No | No |
| `changed_by` |  | Database user who made the change. | Yes | No |
| `changed_at` |  | Date and time of the change. | Yes | No |
