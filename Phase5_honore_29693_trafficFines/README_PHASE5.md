# Phase V: PL/SQL Development

**Student:** NGOGA Honore · **ID:** 29693 · **Group:** wed · **Course:** INSY 8311, Database Development with PL/SQL · **Instructor:** Eric Maniraguha
**Project:** TrafficFineTrack (repository `honore_29693_trafficFines`) · PDB `wed_29693_honore_traffic_db` · user `honore_admin`

## Contents

| Folder / file | What it holds |
|---|---|
| `plsql/functions/` | 5 functions: get parameter, fine balance, late surcharge, repeat offender, channel active |
| `plsql/procedures/` | 5 procedures: issue fine, record payment (IN OUT), apply late surcharges (BULK COLLECT / FORALL), reverse payment, driver account (cursor) |
| `plsql/packages/` | `pkg_fine_service` specification and body |
| `plsql/analytics/` | 5 analytic queries (RANK, running total, LAG, NTILE, ranking) |
| `plsql/README.md` | Explanation of every object |
| `tests/` | Test setup, tests for functions, procedures, package and transactions (SAVEPOINT / ROLLBACK), test report |
| `screenshots/` | Test results in SQL Developer |
| `run_phase5.sql` | Compiles everything and runs all tests; outputs go to `outputs/` |

## Results

- All objects compile with 0 errors.
- 48 of 48 tests PASS.

## How to run

```
cd Phase5_honore_29693_trafficFines
sqlplus honore_admin/<your_password>@//localhost:1521/wed_29693_honore_traffic_db "@run_phase5.sql"
```

The same scripts are also in the final project structure (`plsql/`, `tests/phase5/`).
