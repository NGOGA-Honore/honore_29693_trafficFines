# Phase VI: Advanced Programming and Auditing

**Student:** NGOGA Honore · **ID:** 29693 · **Group:** wed · **Course:** INSY 8311, Database Development with PL/SQL · **Instructor:** Eric Maniraguha
**Project:** TrafficFineTrack (repository `honore_29693_trafficFines`) · PDB `wed_29693_honore_traffic_db` · user `honore_admin`

## Contents

| Folder / file | What it holds |
|---|---|
| `plsql/triggers/01_holidays.sql` | Public holidays table (Rwanda, December 2026 and 2027) |
| `plsql/triggers/02_pkg_rule_clock.sql` | Test clock so the rule can be tested on any date |
| `plsql/triggers/03_fn_dml_restriction.sql` | Function: INSERT/UPDATE/DELETE allowed only on weekends that are not holidays |
| `plsql/triggers/04_prc_audit.sql` | Audit procedure (autonomous transaction): every attempt, allowed or denied, is logged |
| `plsql/triggers/05_simple_triggers.sql`, `06_compound_triggers.sql` | Simple and compound triggers that apply the rule and write the audit log |
| `plsql/triggers/07_security.sql` | Clerk role and user (password typed at run time) |
| `tests/` | Rule tests (weekday denied, weekend allowed, holiday denied) and security tests (SQL injection, clerk blocked) |
| `queries/audit_queries.sql` | Queries on the audit log |
| `trace/` | SQL trace and TKPROF of two transactions |
| `docs/phase6_report.pdf` (and .docx) | Report answering the Phase VI questions |
| `screenshots/` | Test results in SQL Developer |
| `run_phase6.sql` | Runs all Phase VI scripts; outputs go to `outputs/` |

## How to run

```
cd Phase6_honore_29693_trafficFines
sqlplus honore_admin/<your_password>@//localhost:1521/wed_29693_honore_traffic_db "@run_phase6.sql"
```

On a weekday the rule blocks changes. To test on a weekday, first run `EXEC pkg_rule_clock.set_test_date(DATE '2026-12-12')` (a Saturday) in the same session.

The same scripts are also in the final project structure (`plsql/triggers/`, `tests/phase6/`, `trace/`).
