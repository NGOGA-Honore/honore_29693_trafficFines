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
_Run `python scripts/phase2_fill.py` after placing the CSV in `data/raw/` to fill in this block._
<!-- FACTS:END -->

## Data quality (counts only, nothing fixed yet)

Nothing was corrected. The cleaning is done in Phase IV, using the checklist at the end of `docs/design/normalization.md`.

<!-- QUALITY:START -->
_Run `python scripts/phase2_fill.py` after placing the CSV in `data/raw/` to fill in this block._
<!-- QUALITY:END -->

## Known limits of this dataset

- It records violations only. It has **no fine amounts and no payments**; the fine schedule and the payments in my database are designed and simulated, and are labelled that way.
- It has no driver or vehicle identifier, so my vehicle and driver records are built from combinations of attributes. They approximate real vehicles and drivers.
- It is US county data used as a structural stand-in. I did not find a public violation-level dataset for Rwanda.
