# Phase IV: Tables, Data Loading and Validation

**Student:** NGOGA Honore · **ID:** 29693 · **Group:** wed · **Course:** INSY 8311, Database Development with PL/SQL · **Instructor:** Eric Maniraguha
**Project:** TrafficFineTrack (repository `honore_29693_trafficFines`) · PDB `wed_29693_honore_traffic_db` · user `honore_admin`

## Contents

| Folder / file | What it holds |
|---|---|
| `docs/design/erd.png`, `erd.dot` | Final ERD of the Oracle tables |
| `docs/design/data_dictionary.md` | Data dictionary: every table, column, type, constraint and why it exists |
| `database/ddl/` | 00 drop, 01 tables, 02 named constraints, 03 indexes, 04 views |
| `database/dml/` | 05 SQL*Loader staging, 06 cleaning, 07 load into the final tables |
| `database/tests/` | 08 constraint tests, 09 cascade tests, 10 validation (row counts, orphans, rules) |
| `queries/` | q01 joins, q02 GROUP BY, q03 subqueries, q04 views, q05 EXPLAIN PLAN before/after an index |
| `data/` | First 5 000 rows of the dataset (ARFF and CSV) and the conversion script |
| `screenshots/` | Results of every test and query, taken in SQL Developer |
| `run_phase4.sql` | Runs all Phase IV scripts in order and saves each output in `outputs/` |

## Results

- 12 tables loaded; FINE 1 787 rows, PAYMENT 1 595 rows.
- All constraints are named (no SYS_C names).
- EXPLAIN PLAN for q05: full scan (cost 15) became an index range scan (cost 8) after the index.

## How to run

```
cd Phase4_honore_29693_trafficFines
sqlplus honore_admin/<your_password>@//localhost:1521/wed_29693_honore_traffic_db "@run_phase4.sql"
```

The same scripts are also in the final project structure at the root of the repository (`database/`, `queries/`, `tests/phase4/`).
