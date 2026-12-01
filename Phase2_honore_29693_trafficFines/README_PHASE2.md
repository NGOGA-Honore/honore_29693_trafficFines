# Phase II: Data Sourcing, Normalization and Logical Design

**Student:** NGOGA Honore · **ID:** 29693 · **Course:** INSY 8311, Database Development with PL/SQL · **Instructor:** Eric Maniraguha
**Project:** TrafficFineTrack (repository `honore_29693_trafficFines`)

## Contents

| Path | Phase II task |
|---|---|
| `data/raw/Traffic_violations_first5000.arff` | 1. The raw data: the first 5,152 records of the downloaded file, copied unchanged |
| `data/dataset_card.md` | 1 and 2. Source, licence, format, size, date, what one record is, and the data-quality counts |
| `docs/design/normalization.md` | 3, 4 and 5. UNF → 1NF → 2NF → 3NF with real rows, the dependency removed at each split, the mapping of every raw field, the cleaning checklist and the one-record trace for the class demo |
| `docs/design/erd.png` (+ `erd.dot`) | 6. Logical ERD in crow's-foot notation, 12 tables |
| `docs/design/data_dictionary.md` | 6. Every column: key, meaning, required, unique (no Oracle types yet) |
| `scripts/phase2_fill.py` | Reads the raw file and writes the counts and the real sample rows into the two documents |

## How the raw file was made

The full dataset (OpenML `Traffic_violations`, 1,578,154 rows, 665 MB) is too big for GitHub. I kept the full download outside the repository and copied its first 5,200 lines (the column header and the first records) with one command, without changing any value:

```powershell
Get-Content dataset.arff -Encoding UTF8 -TotalCount 5200 | Out-File data\raw\Traffic_violations_first5000.arff -Encoding utf8
```

The dataset card gives the SHA-256 of the file in the repository.

## How to reproduce the counts and the sample rows

From the repository root (Python 3, no extra packages):

```
python scripts/phase2_fill.py
```

It only reads `data/raw/` and rewrites the marked blocks of `dataset_card.md` and `normalization.md`.

## In-class demo (5 minutes)

Open the raw file, pick one record, and follow the table in section 9 of `normalization.md`: it shows each value of that record and the table and column where it ends up.
