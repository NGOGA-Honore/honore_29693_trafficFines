# Dataset Card: Traffic Violations (Montgomery County, Maryland)

Project: TrafficFineTrack · Student: NGOGA Honore, ID 29693 · Course: INSY 8311

## Source

| Item | Value |
|---|---|
| Name | Traffic Violations (OpenML name: `Traffic_violations`, dataset 42132) |
| Original publisher | Montgomery County of Maryland (USA), open data portal. Dataset page: https://data.montgomerycountymd.gov/d/4mse-ku6q |
| Copy used | OpenML, https://www.openml.org/d/42132, uploaded 13 September 2019. A full copy of the county data: 1,578,154 rows and 43 columns. |
| Why a copy | The county portal returned "403 Forbidden" from my network, so I could not download from it. OpenML publishes the same county data. |
| Format | ARFF (OpenML's text format: a header that lists the columns, then one comma-separated row per record) |
| Licence | OpenML lists this copy as Public Domain (CC0). The county's own Data.gov record states no licence. Either way the data is public government data, used here for education only. |
| How it was prepared | The full file is far too big for GitHub, so `data/raw/` holds the **first rows of the downloaded file, copied unchanged** with one command (see README_PHASE2.md). No value was edited, removed or reordered. The full file stays on my computer. |

## What one record represents

One row is **one charge recorded at one police traffic stop**: the date, time and place of the stop, the unit that made it, the vehicle that was stopped, the charge, and whether the outcome was a warning or a citation. A stop with several charges appears on several rows.

The columns are in lower case with underscores (for example `date_of_stop`), as OpenML names them.

## Personal data

The publisher states that information that can uniquely identify the vehicle, the owner or the officer is not published, so the file holds no names, phone numbers, plate numbers or ID numbers. The file does contain race, gender and driver city. They are kept in the raw file untouched, as required, and they are **not loaded** into any table of the database (see the mapping in `docs/design/normalization.md`).

## File facts

<!-- FACTS:START -->
| Item | Value |
|---|---|
| File | `data/raw/Traffic_violations_first5000.arff` |
| Records (rows, excluding the header) | 5152 |
| Columns | 43 |
| File size | 2252.8 KB |
| SHA-256 of the file (proof it was not changed) | `5a23246fe2b3dda9fde437ce40ace6409002c78cf6e70effde0d1d99ab167453` |
| Date collected (file timestamp) | 2026-11-30 |
| Header as downloaded | `seqid`, `date_of_stop`, `time_of_stop`, `agency`, `subagency`, `description`, `location`, `latitude`, `longitude`, `accident`, `belts`, `personal_injury`, `property_damage`, `fatal`, `commercial_license`, `hazmat`, `commercial_vehicle`, `alcohol`, `work_zone`, `search_conducted`, `search_disposition`, `search_outcome`, `search_reason`, `search_reason_for_stop`, `search_type`, `search_arrest_reason`, `state`, `vehicletype`, `year`, `make`, `model`, `color`, `violation_type`, `charge`, `article`, `contributed_to_accident`, `race`, `gender`, `driver_city`, `driver_state`, `dl_state`, `arrest_type`, `geolocation` |
<!-- FACTS:END -->

## Data quality (counts only, nothing fixed yet)

Nothing was corrected. The cleaning is done in Phase IV, using the checklist at the end of `docs/design/normalization.md`.

<!-- QUALITY:START -->
### Checks run on Traffic_violations_first5000.arff (counts, nothing was changed)

| # | Check | Result |
|---|---|---|
| 1 | Records in the file | 5152 |
| 2 | Columns in the file | 43 (documented columns not in the file: none; extra columns: none) |
| 3 | Missing (empty) values per column | date_of_stop 0; time_of_stop 0; location 0; latitude 0; longitude 0; subagency 0; description 0; charge 0; article 183; violation_type 0; state 0; vehicletype 0; year 16; make 16; model 16; color 35; driver_state 0; dl_state 0 |
| 4 | Placeholder text instead of a value (UNKNOWN, N/A, NONE...) | none found |
| 5 | Date Of Stop stored as text, by format | MM/DD/YYYY 5152; range of valid dates 2019-09-01 to 2019-09-11 |
| 6 | Time Of Stop that is not a valid time | 0 |
| 7 | Latitude/Longitude: not numeric; both zero; numeric but outside the county box (lat 38.9-39.4, lon -77.6 to -76.8, approximate) | 0; 251; 0 |
| 8 | Vehicle Year: not a number; zero; outside 1950-2027 | 0; 10; 8 |
| 9 | Make: distinct raw values; distinct after ignoring case and punctuation; groups with more than one spelling | 158; 156; 2 (e.g. LAND ROVER/LANDROVER; BMW/BMW`) |
| 10 | Model: distinct raw values; distinct after ignoring case and punctuation; groups with more than one spelling | 538; 523; 15 (e.g. RAV 4/RAV4; CR-V/CRV; F-250/F250) |
| 11 | Color: distinct raw values; distinct after ignoring case and punctuation; groups with more than one spelling | 23; 23; 0 |
| 12 | Violation Type values | Warning 3176, Citation 1793, ESERO 183 |
| 13 | Accident: distinct values (flags stored as text) | No 4999, Yes 153 |
| 14 | Fatal: distinct values (flags stored as text) | No 5152 |
| 15 | Contributed To Accident: distinct values (flags stored as text) | False 4999, True 153 |
| 16 | Charge: distinct codes; codes that are not purely numeric | 260; 255 |
| 17 | Charge codes that have more than one description | 64 of 260 |
| 18 | Exact duplicate rows (all columns except SeqID) | 3 |
| 19 | Duplicate tickets (same stop details and same charge, extra rows) | 16 |
| 20 | Distinct stops; stops that carry two or more charges | 2925; 1068 |
| 21 | Demographic columns present in the raw file (not loaded, see mapping) | race, gender, driver_city |
<!-- QUALITY:END -->

## Known limits of this dataset

- It records violations only. It has **no fine amounts and no payments**; the fine schedule and the payments in my database are designed and simulated, and are labelled that way.
- It has a stop identifier (`seqid`) but no driver or vehicle identifier, so my vehicle and driver records are built from combinations of attributes. They approximate real vehicles and drivers.
- The rows kept in `data/raw/` are the first rows of the full file and cover only 1 to 11 September 2019. The full file spans 2,810 distinct dates. The sample is large enough for the design and the PL/SQL work; the full file can be loaded later with the same method.
- It is US county data used as a structural stand-in. I did not find a public violation-level dataset for Rwanda.
