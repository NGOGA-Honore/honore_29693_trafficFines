# Phase II: Data Sourcing, Normalization and Logical Design

**Student:** NGOGA Honore · **ID:** 29693 · **Course:** INSY 8311, Database Development with PL/SQL · **Instructor:** Eric Maniraguha
**Project:** TrafficFineTrack (repository `honore_29693_trafficFines`)

## What is in this package

| Path | Phase II task |
|---|---|
| `data/raw/` | 1. The raw CSV, exactly as downloaded (never edited) |
| `data/dataset_card.md` | 1 and 2. Source, licence, format, size, date, what one record is, and the quality counts |
| `docs/design/normalization.md` | 3, 4 and 5. Entities, UNF → 1NF → 2NF → 3NF with real rows, field mapping, cleaning checklist, in-class record trace |
| `docs/design/erd.png` (+ `erd.dot` source) | 6. Logical ERD in crow's-foot notation, 12 tables |
| `docs/design/data_dictionary.md` | 6. Every column: key, meaning, required, unique (no Oracle types yet) |
| `scripts/phase2_fill.py` | Reads the raw CSV and writes the counts and real rows into the two documents |

## Steps to finish (about 10 minutes)

**1. Download the raw data into `data/raw/`** (do not open and re-save it):

```bash
# Mac / Linux / Git Bash
curl -L -o data/raw/traffic_violations_raw.csv 'https://data.montgomerycountymd.gov/resource/4mse-ku6q.csv?$limit=5000'
```

```powershell
# Windows PowerShell
Invoke-WebRequest -Uri 'https://data.montgomerycountymd.gov/resource/4mse-ku6q.csv?$limit=5000' -OutFile data\raw\traffic_violations_raw.csv
```

This gives the first 5,000 rows, far above the 500 required, and small enough for GitHub (limit 100 MB per file). If the address does not work, open https://data.montgomerycountymd.gov/d/4mse-ku6q, use the **API** button to copy the CSV endpoint, and keep the row limit.

**2. Fill the documents from the real file:**

```bash
python scripts/phase2_fill.py
```

It replaces only the blocks between the `<!-- ...:START -->` and `<!-- ...:END -->` markers. It never touches the raw file. You can run it again at any time.

**3. Read both documents once.** Check the quality counts, and check that the sample rows in `normalization.md` look sensible. If the Montgomery County portal shows a licence on its About panel, update the Licence line in `data/dataset_card.md`.

**4. Copy `data/`, `docs/design/` and `scripts/` into your repository** and push.

## In-class demo (5 minutes)

Open the raw file, pick one record, and follow the table in section 9 of `normalization.md`: it shows each value of that record and the table and column where it ends up.
