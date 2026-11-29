# Normalization: UNF → 1NF → 2NF → 3NF

Student: NGOGA Honore, ID 29693 · Project: TrafficFineTrack · Course: INSY 8311

The rows in every table below are **real rows from `data/raw/`**. The same few records are followed from step to step, so you can see where each value goes. Identifiers such as `stop_ref`, `vehicle_id` and `unit_id` are numbered inside this sample only; the real identifiers are generated in Phase IV.

## 0. Starting point and one assumption

The raw file is one wide table. One row holds one charge recorded at one traffic stop, together with the stop, the unit, the vehicle and the driver state. The file has no vehicle identifier and no driver identifier. I therefore treat two rows as the **same stop** when they share the date, time, location, unit and the vehicle attributes (state, type, year, make, model, color). This is an approximation and is stated again in the dataset card.

## 1. UNF (unnormalised form)

<!-- UNF:START -->
_Run `python scripts/phase2_fill.py` to insert real rows here._
<!-- UNF:END -->

**Problem:** every row repeats the stop, unit and vehicle details next to one charge. A stop with several charges appears on several rows, so the charges form a **repeating group** inside the stop. The `Geolocation` column (when the file has it) holds latitude and longitude as one text value, which is not atomic.

## 2. 1NF (first normal form)

<!-- NF1:START -->
_Run `python scripts/phase2_fill.py` to insert real rows here._
<!-- NF1:END -->

**Removed: the repeating group.** There is now one row per (stop, charge) and every column holds a single value. `Geolocation` is dropped because `Latitude` and `Longitude` already hold its two values separately. Key: (`stop_ref`, `charge`).

## 3. 2NF (second normal form)

Key of the 1NF table: (`stop_ref`, `charge`). Three tables result.

**STOP: attributes that depend on `stop_ref` only**

<!-- NF2_STOP:START -->
_Run `python scripts/phase2_fill.py` to insert real rows here._
<!-- NF2_STOP:END -->

**Removed: a partial dependency.** Date, time, location, unit, vehicle attributes and driver state depend only on the stop, which is half of the key, so they move out of the (stop, charge) table.

**VIOLATION_TYPE: attributes that depend on `charge` only**

<!-- NF2_TYPE:START -->
_Run `python scripts/phase2_fill.py` to insert real rows here._
<!-- NF2_TYPE:END -->

**Removed: a partial dependency.** The description and article of a charge depend only on the charge code, the other half of the key.

**VIOLATION: attributes that depend on the whole key (stop and charge)**

<!-- NF2_VIOLATION:START -->
_Run `python scripts/phase2_fill.py` to insert real rows here._
<!-- NF2_VIOLATION:END -->

Whether the outcome is a warning or a citation depends on the charge **at that stop**, so it stays here. This table is the **junction table** that resolves the many-to-many link between STOP and VIOLATION_TYPE: a stop can carry many charges, and a charge appears at many stops.

## 4. 3NF (third normal form)

Three more splits remove transitive dependencies from STOP.

**AGENCY_UNIT**

<!-- NF3_UNIT:START -->
_Run `python scripts/phase2_fill.py` to insert real rows here._
<!-- NF3_UNIT:END -->

**Removed: a transitive dependency.** The agency depends on the unit (stop → unit → agency), not directly on the stop, so unit and agency move to their own table.

**VEHICLE**

<!-- NF3_VEHICLE:START -->
_Run `python scripts/phase2_fill.py` to insert real rows here._
<!-- NF3_VEHICLE:END -->

**Removed: a transitive dependency.** State, type, year, make, model and color describe the vehicle (stop → vehicle → attributes), not the stop. One vehicle can be stopped many times, so its attributes are stored once.

**DRIVER**

<!-- NF3_DRIVER:START -->
_Run `python scripts/phase2_fill.py` to insert real rows here._
<!-- NF3_DRIVER:END -->

**Removed: a transitive dependency.** Driver state and licence state describe the driver, not the stop. Because the source has no driver identity, a driver record is generated for each vehicle, and the two states are taken from the rows of that vehicle. Phase IV documents the exact rule.

**STOP (after 3NF)**

<!-- NF3_STOP:START -->
_Run `python scripts/phase2_fill.py` to insert real rows here._
<!-- NF3_STOP:END -->

**VIOLATION (after 3NF)**

<!-- NF3_VIOLATION:START -->
_Run `python scripts/phase2_fill.py` to insert real rows here._
<!-- NF3_VIOLATION:END -->

**VIOLATION_TYPE (unchanged)**

<!-- NF3_TYPE:START -->
_Run `python scripts/phase2_fill.py` to insert real rows here._
<!-- NF3_TYPE:END -->

Every non-key column of every table now depends on the key, the whole key and nothing but the key. The result is six tables from the raw data: AGENCY_UNIT, DRIVER, VEHICLE, STOP, VIOLATION_TYPE and VIOLATION.

## 5. Tables that do not come from the raw data

The dataset has no fines or payments, so six more tables carry the business rules and are filled by my PL/SQL: FINE, PAYMENT, FINE_STATUS, PAYMENT_CHANNEL, SYSTEM_PARAMETER and AUDIT_LOG. The full model has 12 tables (see `erd.png` and `data_dictionary.md`).

VIOLATION_TYPE also gets two designed columns, `severity` and `base_fine`. They are my fine schedule, not official Rwandan amounts. The number of days to pay and the late fee are rows in SYSTEM_PARAMETER, not fixed in the schema, because the deadline reported by my sources differs (30 days in my Phase 0 research, 3 days on a later reading of the Rwanda National Police page). The value can change without touching a table.

## 6. Changes from my Phase 0 plan

| Phase 0 | Phase II | Reason |
|---|---|---|
| `violation` held date, time, place and vehicle | New `stop` table; `violation` links a stop to a charge | Normalization: stop details repeat across charges |
| Duplicate ticket: same vehicle, charge, date and time | Unique (`stop_id`, `charge_code`) in VIOLATION | The same rule on the new structure |
| Fine status as a column | `fine_status` lookup table | One definition of each status |
| Payment channel as a column | `payment_channel` lookup table | One definition of each channel |
| (none) | `agency_unit` table | SubAgency determines Agency (transitive dependency) |
| (none) | `fine.amount_paid` running total | Lets the overpayment trigger check the fine without reading PAYMENT (avoids a mutating-table error) |

## 7. Mapping of every raw field

Raw column names are written as on the county portal. In the OpenML copy the same columns appear in lower case with underscores (for example `date_of_stop`); the mapping is identical. A column that the downloaded file does not contain is simply left empty in the target table; the dataset card lists which ones are missing.

| Raw column | Target table.column | Conversion needed in Phase IV |
|---|---|---|
| SeqID (API file only) | VIOLATION.source_seq_id | None; kept to trace a row back to the raw file |
| Date Of Stop | STOP.stop_date | Text to DATE; the file may mix `MM/DD/YYYY` and ISO formats |
| Time Of Stop | STOP.stop_time | Text to a time of day (`HH24:MI:SS`) |
| Agency | AGENCY_UNIT.agency_name | Trim spaces, one spelling |
| SubAgency | AGENCY_UNIT.unit_name | Trim spaces, one spelling |
| Description | VIOLATION_TYPE.description | Trim; resolve codes that have several descriptions |
| Location | STOP.location_text | Trim spaces |
| Latitude | STOP.latitude | Text to NUMBER; treat 0 and out-of-area values as missing |
| Longitude | STOP.longitude | Text to NUMBER; treat 0 and out-of-area values as missing |
| Accident | STOP.accident_flag | Yes/No text to a one-character flag |
| Fatal | STOP.fatal_flag | Yes/No text to a one-character flag |
| State | VEHICLE.reg_state | Trim, upper case |
| VehicleType | VEHICLE.vehicle_type | Trim, one spelling per type |
| Year | VEHICLE.model_year | Text to NUMBER; treat 0 and impossible years as missing |
| Make | VEHICLE.make | Upper case, merge spelling variants |
| Model | VEHICLE.model | Upper case, merge spelling variants |
| Color | VEHICLE.color | Upper case, merge spelling variants |
| Violation Type | VIOLATION.violation_kind | Trim; Warning or Citation (other values are checked) |
| Charge | VIOLATION.charge_code, VIOLATION_TYPE.charge_code | Keep as text; trim |
| Article | VIOLATION_TYPE.article | Trim |
| Contributed To Accident | VIOLATION.contributed_flag | Yes/No text to a one-character flag |
| Driver State | DRIVER.driver_state | Trim, upper case |
| DL State | DRIVER.license_state | Trim, upper case |
| Belts, Personal Injury, Property Damage | not loaded | Dropped: no planned rule or report uses them |
| Commercial License, HAZMAT, Commercial Vehicle, Alcohol, Work Zone | not loaded | Dropped: not needed for fines and repeat-offender rules |
| Search Conducted, Search Disposition, Search Outcome, Search Reason, Search Reason For Stop, Search Type, Search Arrest Reason, Arrest Type | not loaded | Dropped: about what happened to a person during the stop, not about the fine |
| Race, Gender, Driver City | not loaded | Dropped: demographic or location details of a person |
| Geolocation | STOP.latitude and STOP.longitude, only if the file has no separate Latitude and Longitude columns | Text `(lat, lon)` split into two NUMBER values; otherwise dropped because it repeats Latitude and Longitude |
| (generated) | FINE.*, PAYMENT.*, FINE_STATUS.*, PAYMENT_CHANNEL.*, SYSTEM_PARAMETER.*, AUDIT_LOG.*, VIOLATION_TYPE.severity and base_fine, all generated keys | Created by my fine schedule and the PL/SQL rules |

## 8. Cleaning checklist for Phase IV

1. Convert `Date Of Stop` and `Time Of Stop` from text and handle unparseable values (counts are in the dataset card).
2. Convert `Latitude`, `Longitude` and `Year` to numbers; set zero and impossible values to missing.
3. Convert the Yes/No text columns (`Accident`, `Fatal`, `Contributed To Accident`) to one flag format.
4. Merge spelling variants of `Make`, `Model` and `Color`; trim and upper-case the state columns.
5. Remove exact duplicate rows and duplicate tickets found in the quality counts.
6. Settle charge codes that carry more than one description.
7. Generate `vehicle`, `driver` and `agency_unit` keys from the distinct combinations, then load `stop` and `violation`.

## 9. In-class demo: where one record goes (5 minutes)

<!-- TRACE:START -->
_Run `python scripts/phase2_fill.py` to insert a real record here._
<!-- TRACE:END -->
