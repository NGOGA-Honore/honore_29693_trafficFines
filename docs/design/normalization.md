# Normalization: UNF → 1NF → 2NF → 3NF

Student: NGOGA Honore, ID 29693 · Project: TrafficFineTrack · Course: INSY 8311

The rows in every table below are **real rows from `data/raw/`**. The same few records are followed from step to step, so you can see where each value goes. Identifiers such as `stop_ref`, `vehicle_id` and `unit_id` are numbered inside this sample only; the real identifiers are generated in Phase IV.

## 0. Starting point

The raw file is one wide table. One row holds one charge recorded at one traffic stop, together with the stop, the unit, the vehicle and the driver state. The file has a `seqid` column that identifies the stop: every charge of the same stop repeats the same `seqid`. I checked it on the 5,152 records in `data/raw/`: there are 2,925 distinct `seqid` values, they match one-to-one the 2,925 distinct combinations of date, time, location, unit and vehicle, and no `seqid` belongs to more than one vehicle. So `seqid` is the key of the stop, and in the tables below `stop_ref` is the sample number of a `seqid`.

The file has **no vehicle identifier and no driver identifier**. My vehicle and driver records are therefore built from the vehicle attributes, which is an approximation stated again in the dataset card.

## 1. UNF (unnormalised form)

<!-- UNF:START -->
| date_of_stop | time_of_stop | agency | subagency | location | state | year | make | model | color | charge | violation_type |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 09/11/2019 | 09:20:00 | MCP | 4th District, Wheaton | CONNECTICUT AVE / DEAN RD | MD | 2016 | NISSAN | NV200 | BLACK | 13-409(b) | Warning |
| 09/11/2019 | 09:20:00 | MCP | 4th District, Wheaton | CONNECTICUT AVE / DEAN RD | MD | 2016 | NISSAN | NV200 | BLACK | 21-301(b) | Warning |
| 09/11/2019 | 09:56:00 | MCP | 2nd District, Bethesda | 27 @ SWEEPSTAKES RD | MD | 2005 | NISSAN | MURANO | MAROON | 64* | ESERO |
| 09/11/2019 | 09:42:00 | MCP | 1st District, Rockville | FREDERICK RD / REDLAND RD | MD | 2017 | TOYT | TUNDRA | GRAY | 21-201(a1) | Warning |
<!-- UNF:END -->

**Problem:** every row repeats the stop, unit and vehicle details next to one charge. A stop with several charges appears on several rows, so the charges form a **repeating group** inside the stop. The `Geolocation` column (when the file has it) holds latitude and longitude as one text value, which is not atomic.

## 2. 1NF (first normal form)

<!-- NF1:START -->
| stop_ref | charge | date | time | location | make | model | year | unit | violation_kind |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 13-409(b) | 09/11/2019 | 09:20:00 | CONNECTICUT AVE / DEAN RD | NISSAN | NV200 | 2016 | 4th District, Wheaton | Warning |
| 1 | 21-301(b) | 09/11/2019 | 09:20:00 | CONNECTICUT AVE / DEAN RD | NISSAN | NV200 | 2016 | 4th District, Wheaton | Warning |
| 2 | 64* | 09/11/2019 | 09:56:00 | 27 @ SWEEPSTAKES RD | NISSAN | MURANO | 2005 | 2nd District, Bethesda | ESERO |
| 3 | 21-201(a1) | 09/11/2019 | 09:42:00 | FREDERICK RD / REDLAND RD | TOYT | TUNDRA | 2017 | 1st District, Rockville | Warning |
<!-- NF1:END -->

**Removed: the repeating group.** There is now one row per (stop, charge) and every column holds a single value. `Geolocation` is dropped because `Latitude` and `Longitude` already hold its two values separately. Key: (`stop_ref`, `charge`).

## 3. 2NF (second normal form)

Key of the 1NF table: (`stop_ref`, `charge`). Three tables result.

**STOP: attributes that depend on `stop_ref` only**

<!-- NF2_STOP:START -->
| stop_ref | date | time | location | agency | unit | make | model | year | color | driver_state |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 09/11/2019 | 09:20:00 | CONNECTICUT AVE / DEAN RD | MCP | 4th District, Wheaton | NISSAN | NV200 | 2016 | BLACK | MD |
| 2 | 09/11/2019 | 09:56:00 | 27 @ SWEEPSTAKES RD | MCP | 2nd District, Bethesda | NISSAN | MURANO | 2005 | MAROON | MD |
| 3 | 09/11/2019 | 09:42:00 | FREDERICK RD / REDLAND RD | MCP | 1st District, Rockville | TOYT | TUNDRA | 2017 | GRAY | MD |
<!-- NF2_STOP:END -->

**Removed: a partial dependency.** Date, time, location, unit, vehicle attributes and driver state depend only on the stop, which is half of the key, so they move out of the (stop, charge) table.

**VIOLATION_TYPE: attributes that depend on `charge` only**

<!-- NF2_TYPE:START -->
| charge | description | article |
|---|---|---|
| 13-409(b) | FAILURE TO DISPLAY REGISTRATION CARD UPON DEMAND BY POLICE OFFICER | Transportation Article |
| 21-301(b) | FAILURE OF DRIVER DRIVING BELOW NORMAL SPEED OF TRAFFIC TO KEEP RIGHT | Transportation Article |
| 64* | STOP LIGHTS (*) |  |
| 21-201(a1) | DRIVER FAILURE TO OBEY PROPERLY PLACED TRAFFIC CONTROL DEVICE INSTRUCTIONS | Transportation Article |
<!-- NF2_TYPE:END -->

**Removed: a partial dependency.** The description and article of a charge depend only on the charge code, the other half of the key. In the raw file 64 of the 260 charge codes appear with more than one wording (for example `FAIL TO DISPLAY REG. CARD ON DEMAND` and `FAILURE TO DISPLAY REGISTRATION CARD UPON DEMAND BY POLICE OFFICER`). They are abbreviation and spacing variants of one offence, so the dependency charge → description still holds; Phase IV keeps the most frequent wording of each code. The `article` is the same for every row of a code, and it is empty for ESERO rows.

**VIOLATION: attributes that depend on the whole key (stop and charge)**

<!-- NF2_VIOLATION:START -->
| stop_ref | charge | violation_kind | contributed |
|---|---|---|---|
| 1 | 13-409(b) | Warning | False |
| 1 | 21-301(b) | Warning | False |
| 2 | 64* | ESERO | False |
| 3 | 21-201(a1) | Warning | False |
<!-- NF2_VIOLATION:END -->

Whether the outcome is a warning, a citation or an ESERO (safety equipment repair order) depends on the charge **at that stop**, so it stays here. This table is the **junction table** that resolves the many-to-many link between STOP and VIOLATION_TYPE: a stop can carry many charges, and a charge appears at many stops.

## 4. 3NF (third normal form)

Three more splits remove transitive dependencies from STOP.

**AGENCY_UNIT**

<!-- NF3_UNIT:START -->
| unit_id | agency_name | unit_name |
|---|---|---|
| 1 | MCP | 4th District, Wheaton |
| 2 | MCP | 2nd District, Bethesda |
| 3 | MCP | 1st District, Rockville |
<!-- NF3_UNIT:END -->

**Removed: a transitive dependency.** The agency depends on the unit (stop → unit → agency), not directly on the stop, so unit and agency move to their own table.

**VEHICLE**

<!-- NF3_VEHICLE:START -->
| vehicle_id | driver_id | reg_state | vehicle_type | model_year | make | model | color |
|---|---|---|---|---|---|---|---|
| 1 | 1 | MD | 02 - Automobile | 2016 | NISSAN | NV200 | BLACK |
| 2 | 2 | MD | 02 - Automobile | 2005 | NISSAN | MURANO | MAROON |
| 3 | 3 | MD | 05 - Light Duty Truck | 2017 | TOYT | TUNDRA | GRAY |
<!-- NF3_VEHICLE:END -->

**Removed: a transitive dependency.** State, type, year, make, model and color describe the vehicle (stop → vehicle → attributes), not the stop. One vehicle can be stopped many times, so its attributes are stored once.

**DRIVER**

<!-- NF3_DRIVER:START -->
| driver_id | driver_state | license_state |
|---|---|---|
| 1 | MD | MD |
| 2 | MD | MD |
| 3 | MD | MD |
<!-- NF3_DRIVER:END -->

**Removed: a transitive dependency.** Driver state and licence state describe the driver, not the stop. Because the source has no driver identity, a driver record is generated for each vehicle, and the two states are taken from the rows of that vehicle. Phase IV documents the exact rule.

**STOP (after 3NF)**

<!-- NF3_STOP:START -->
| stop_id | vehicle_id | unit_id | source_seq_id | stop_date | stop_time | location_text | latitude | longitude | accident_flag | fatal_flag |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | 1 | 7279da6e-cb4c-4b22-9c1f-63bbd52b1331 | 09/11/2019 | 09:20:00 | CONNECTICUT AVE / DEAN RD | 39.071234999999994 | -77.076675 | No | No |
| 2 | 2 | 2 | fdcc1a6b-4854-4cde-bb60-248f478fa5b6 | 09/11/2019 | 09:56:00 | 27 @ SWEEPSTAKES RD | 39.259626666666705 | -77.22376 | No | No |
| 3 | 3 | 3 | 842dad60-5edf-47a8-9e94-c7e6da729498 | 09/11/2019 | 09:42:00 | FREDERICK RD / REDLAND RD | 39.11286 | -77.162435 | No | No |
<!-- NF3_STOP:END -->

**VIOLATION (after 3NF)**

<!-- NF3_VIOLATION:START -->
| violation_id | stop_id | charge_code | violation_kind | contributed_flag |
|---|---|---|---|---|
| 1 | 1 | 13-409(b) | Warning | False |
| 2 | 1 | 21-301(b) | Warning | False |
| 3 | 2 | 64* | ESERO | False |
| 4 | 3 | 21-201(a1) | Warning | False |
<!-- NF3_VIOLATION:END -->

**VIOLATION_TYPE (unchanged)**

<!-- NF3_TYPE:START -->
| charge | description | article |
|---|---|---|
| 13-409(b) | FAILURE TO DISPLAY REGISTRATION CARD UPON DEMAND BY POLICE OFFICER | Transportation Article |
| 21-301(b) | FAILURE OF DRIVER DRIVING BELOW NORMAL SPEED OF TRAFFIC TO KEEP RIGHT | Transportation Article |
| 64* | STOP LIGHTS (*) |  |
| 21-201(a1) | DRIVER FAILURE TO OBEY PROPERLY PLACED TRAFFIC CONTROL DEVICE INSTRUCTIONS | Transportation Article |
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

Raw column names are written as on the county portal. In the OpenML copy the same columns appear in lower case with underscores (for example `date_of_stop`); the mapping is identical. The downloaded file contains all 43 documented columns.

| Raw column | Target table.column | Conversion needed in Phase IV |
|---|---|---|
| SeqID | STOP.source_seq_id | None; a UUID that identifies the stop. It is repeated on each charge row of the stop and is unique per stop in STOP |
| Date Of Stop | STOP.stop_date | Text `MM/DD/YYYY` to DATE (all 5,152 sample rows use this format) |
| Time Of Stop | STOP.stop_time | Text to a time of day (`HH24:MI:SS`) |
| Agency | AGENCY_UNIT.agency_name | Trim spaces, one spelling |
| SubAgency | AGENCY_UNIT.unit_name | Trim spaces, one spelling |
| Description | VIOLATION_TYPE.description | Trim; resolve codes that have several descriptions |
| Location | STOP.location_text | Trim spaces |
| Latitude | STOP.latitude | Text to NUMBER; many values have up to 15 decimals, so round; treat 0 as missing |
| Longitude | STOP.longitude | Text to NUMBER; round; treat 0 as missing |
| Accident | STOP.accident_flag | `Yes`/`No` text to a one-character flag |
| Fatal | STOP.fatal_flag | `Yes`/`No` text to a one-character flag |
| State | VEHICLE.reg_state | Trim, upper case |
| VehicleType | VEHICLE.vehicle_type | Trim, one spelling per type |
| Year | VEHICLE.model_year | Text to NUMBER; treat 0 and impossible years as missing |
| Make | VEHICLE.make | Upper case, merge spelling variants |
| Model | VEHICLE.model | Upper case, merge spelling variants |
| Color | VEHICLE.color | Upper case, merge spelling variants |
| Violation Type | VIOLATION.violation_kind | Trim; values found: Warning, Citation, ESERO |
| Charge | VIOLATION.charge_code, VIOLATION_TYPE.charge_code | Keep as text; trim |
| Article | VIOLATION_TYPE.article | Trim; empty for ESERO rows (183 of 5,152) |
| Contributed To Accident | VIOLATION.contributed_flag | `True`/`False` text (different from Accident) to the same one-character flag |
| Driver State | DRIVER.driver_state | Trim, upper case |
| DL State | DRIVER.license_state | Trim, upper case |
| Belts, Personal Injury, Property Damage | not loaded | Dropped: no planned rule or report uses them |
| Commercial License, HAZMAT, Commercial Vehicle, Alcohol, Work Zone | not loaded | Dropped: not needed for fines and repeat-offender rules |
| Search Conducted, Search Disposition, Search Outcome, Search Reason, Search Reason For Stop, Search Type, Search Arrest Reason, Arrest Type | not loaded | Dropped: about what happened to a person during the stop, not about the fine |
| Race, Gender, Driver City | not loaded | Dropped: demographic or location details of a person |
| Geolocation | STOP.latitude and STOP.longitude, only if the file has no separate Latitude and Longitude columns | Text `(lat, lon)` split into two NUMBER values; otherwise dropped because it repeats Latitude and Longitude |
| (generated) | FINE.*, PAYMENT.*, FINE_STATUS.*, PAYMENT_CHANNEL.*, SYSTEM_PARAMETER.*, AUDIT_LOG.*, VIOLATION_TYPE.severity and base_fine, all generated keys | Created by my fine schedule and the PL/SQL rules |

## 8. Cleaning checklist for Phase IV

The counts behind each item are in `data/dataset_card.md`.

1. Convert `Date Of Stop` (text `MM/DD/YYYY`) and `Time Of Stop` (text) to a DATE and a time of day.
2. Convert `Latitude`, `Longitude` and `Year` to numbers. Round the coordinates, and set zero coordinates and impossible years to missing.
3. Convert `Accident` and `Fatal` (`Yes`/`No`) and `Contributed To Accident` (`True`/`False`) to one flag format.
4. Merge spelling variants of `Make` and `Model`; trim and upper-case the state columns.
5. Remove exact duplicate rows, and the duplicate (stop, charge) rows that would break the unique rule on VIOLATION.
6. Standardise the wording of charge codes that have several descriptions (keep the most frequent wording).
7. Generate `vehicle`, `driver` and `agency_unit` keys from the distinct combinations, then load `stop` (with its `seqid`) and `violation`.

## 9. In-class demo: where one record goes (5 minutes)

<!-- TRACE:START -->
Record picked: the first row of the sample above (stop 1, vehicle 1, unit 1 in the sample numbering).

| Raw column | Value in this record | Ends up in |
|---|---|---|
| date_of_stop | 09/11/2019 | STOP.stop_date |
| time_of_stop | 09:20:00 | STOP.stop_time |
| location | CONNECTICUT AVE / DEAN RD | STOP.location_text |
| latitude | 39.071234999999994 | STOP.latitude |
| longitude | -77.076675 | STOP.longitude |
| accident | No | STOP.accident_flag |
| fatal | No | STOP.fatal_flag |
| agency | MCP | AGENCY_UNIT.agency_name |
| subagency | 4th District, Wheaton | AGENCY_UNIT.unit_name |
| state | MD | VEHICLE.reg_state |
| vehicletype | 02 - Automobile | VEHICLE.vehicle_type |
| year | 2016 | VEHICLE.model_year |
| make | NISSAN | VEHICLE.make |
| model | NV200 | VEHICLE.model |
| color | BLACK | VEHICLE.color |
| driver_state | MD | DRIVER.driver_state |
| dl_state | MD | DRIVER.license_state |
| charge | 13-409(b) | VIOLATION.charge_code and VIOLATION_TYPE.charge_code |
| description | FAILURE TO DISPLAY REGISTRATION CARD UPON DEMAND BY POLICE OFFICER | VIOLATION_TYPE.description |
| article | Transportation Article | VIOLATION_TYPE.article |
| violation_type | Warning | VIOLATION.violation_kind |
| contributed_to_accident | False | VIOLATION.contributed_flag |
| seqid | 7279da6e-cb4c-4b22-9c1f-63bbd52b1331 | STOP.source_seq_id |

Dropped columns of this record (reasons in the mapping table): belts, personal_injury, property_damage, commercial_license, hazmat, commercial_vehicle, alcohol, work_zone, search_conducted, search_disposition, search_outcome, search_reason, search_reason_for_stop, search_type, search_arrest_reason, race, gender, driver_city, arrest_type, geolocation
<!-- TRACE:END -->
