# TrafficFineTrack: Traffic Violation, Fine Payment and Arrears Monitor

| | |
|---|---|
| **Student** | NGOGA Honore |
| **Student ID** | 29693 |
| **Group** | wed |
| **Course** | INSY 8311, Database Development with PL/SQL (AUCA, Faculty of Information Technology) |
| **Instructor** | Eric Maniraguha |
| **PDB** | `wed_29693_honore_traffic_db` (Oracle Database 21c XE) |
| **Admin user** | `honore_admin` |
| **Repository** | https://github.com/NGOGA-Honore/honore_29693_trafficFines |

## 1. Problem and objectives

**Problem.** Traffic fines are issued at the roadside or by camera but paid later through another channel. Because issuing and paying are not tied together by one set of enforced rules, unpaid fines, repeat offenders and late penalties are hard to see. In Ahmedabad (India) about 70% of 3.5 million e-challans were unpaid (Srikanth et al., 2020). In Rwanda more than 409,000 drivers were fined for speeding in 2024-2025 (Ntirenganya, 2026), and fines must be paid within a deadline after which a late fee applies (Rwanda National Police, n.d.).

**Main objective.** Build an Oracle PL/SQL database that records traffic violations, issues fines and tracks payments, so that unpaid fines and repeat offenders are detected early and every change is auditable.

**Specific objectives.**

1. Design a normalized (3NF) schema and load it with real violation records.
2. Enforce the business rules in PL/SQL: no duplicate tickets, no overpayment, late surcharge after the due date.
3. Detect repeat offenders and produce arrears reports with cursors and window functions.
4. Record every change and every denied attempt in an audit log; allow changes only on weekends that are not public holidays.
5. Provide a simple Streamlit application so a cashier records a payment through the PL/SQL package.

## 2. Data source

| Item | Value |
|---|---|
| Dataset | Montgomery County of Maryland, *Traffic Violations* (one row = one charge at one traffic stop) |
| Link | https://www.openml.org/d/42132 (copy of https://data.montgomerycountymd.gov/d/4mse-ku6q) |
| Licence | Public Domain (CC0) on OpenML; public government data, used for education |
| Full size | 1,578,154 rows, 43 columns (665 MB, not in GitHub) |
| Used here | first **5,152 rows** (2,252.8 KB), copied unchanged: `data/raw/Traffic_violations_first5000.arff` |
| Dataset card | [data/dataset_card.md](data/dataset_card.md) (21 quality checks, counts only) |

The data has violations only. **Fine amounts, fines and payments are designed and generated** by the project (labelled as designed everywhere). Race, gender and driver city stay in the raw file and are not loaded.

## 3. Phase I – Business Process Modeling

- **Process:** traffic violation recording and fine payment. The officer checks the vehicle and records the violation; a warning ends with no fine, a citation becomes a fine (duplicate tickets are rejected); the driver gets a notice and pays through the gateway, bank or cashier; the system checks the amount is not more than the balance and saves the payment; every night overdue fines are marked and repeat offenders flagged; the supervisor reviews arrears, repeat offenders and the audit history.
- **Swimlanes (5):** Driver / Vehicle owner, Traffic Police, TrafficFineTrack System, Payment Gateway / Bank / Cashier, Supervisor / Manager. **Decisions (5):** Violation found?, Citation or warning?, Duplicate?, Payment successful?, Amount valid?
- **Diagram link (opens in draw.io, editable at any time):** [open and edit the BPMN diagram](https://app.diagrams.net/?title=Rwanda_Traffic_Fine_BPMN.drawio#Uhttps%3A%2F%2Fraw.githubusercontent.com%2FNGOGA-Honore%2Fhonore_29693_trafficFines%2Fmain%2Fdocs%2Fbusiness_process%2FRwanda_Traffic_Fine_BPMN.drawio)
- **View-only link:** [view the BPMN diagram](https://viewer.diagrams.net/?highlight=0000ff&edit=_blank&layers=1&nav=1&title=Rwanda_Traffic_Fine_BPMN.drawio#Uhttps%3A%2F%2Fraw.githubusercontent.com%2FNGOGA-Honore%2Fhonore_29693_trafficFines%2Fmain%2Fdocs%2Fbusiness_process%2FRwanda_Traffic_Fine_BPMN.drawio)
- **Modeling tool:** draw.io (diagrams.net)
- **Source file:** [docs/business_process/Rwanda_Traffic_Fine_BPMN.drawio](docs/business_process/Rwanda_Traffic_Fine_BPMN.drawio). To keep your own editable copy, open the link and use File > Save as (Google Drive or device).
- **Diagram image:** [PNG](docs/business_process/business_process_diagram.png), [PDF](docs/business_process/business_process_diagram.pdf)
- **Explanation:** [docs/business_process/business_process_explanation.pdf](docs/business_process/business_process_explanation.pdf) and [docs/business_process/README.md](docs/business_process/README.md)

## 4. Database design (Phase II and IV)

![ERD](docs/design/erd.png)

- Normalization UNF to 3NF with real rows: [docs/design/normalization.md](docs/design/normalization.md)
- Data dictionary (12 tables, every column, key and rule): [docs/design/data_dictionary.md](docs/design/data_dictionary.md)
- Tables: AGENCY_UNIT, DRIVER, VEHICLE, STOP, VIOLATION_TYPE, VIOLATION, FINE_STATUS, PAYMENT_CHANNEL, SYSTEM_PARAMETER, FINE, PAYMENT, AUDIT_LOG (+ HOLIDAYS in Phase VI). Every constraint and index is named (`pk_`, `fk_`, `uq_`, `ck_`, `nn_`, `idx_`); 0 system names (`SYS_C`).

| Table | Rows after load |
|---|---|
| STOP | 2,925 |
| VIOLATION | 5,137 |
| VIOLATION_TYPE | 260 |
| VEHICLE / DRIVER | 2,759 / 2,759 |
| FINE (designed) | 1,787 |
| PAYMENT (generated) | 1,595 |

## 5. How to run (in order)

You need Oracle 21c XE (or 23ai Free), SQL*Plus or SQL Developer, and Python 3 for the app. Passwords are **typed when a script asks**; they are not stored in this repository (`<your_password>` below).

| Step | Run as | Command (from the repository root folder) |
|---|---|---|
| 1. Create PDB, user, tablespaces, verify | SYS AS SYSDBA | `sqlplus / as sysdba "@database/setup/00_run_all_setup.sql"` (or 01 to 06 one by one) |
| 2. Phase IV: tables, constraints, indexes, views, SQL*Loader staging, cleaning, load, tests, queries | honore_admin | `sqlplus honore_admin/<your_password>@//localhost:1521/wed_29693_honore_traffic_db "@database/run_phase4.sql"` |
| 3. Phase V: functions, procedures, package, analytics, 48 tests | honore_admin | same, with `"@database/run_phase5.sql"` |
| 4. Phase VI: holidays, rule, audit, triggers, security (asks the clerk password), tests, trace | honore_admin | same, with `"@database/run_phase6.sql"` |
| 5. Innovation app | Windows | `innovation/install_requirements.bat` once, then `innovation/run_app.bat`, open http://localhost:8501 |

- Each run script saves its output in `tests/results/phaseN/`.
- The Phase IV brief named `database/tests/`; the Phase VII final structure puts all tests in `tests/`, so the Phase IV test scripts are in `tests/phase4/` (08 to 10).
- Live demo for the defence (one procedure, one function, a denied action and the audit log): `tests/demo/live_demo.sql`.
- To start again from zero: `database/ddl/00_drop_all.sql` (deletes all project data of honore_admin).
- After Phase VI, INSERT/UPDATE/DELETE are **denied on weekdays and holidays**. To rerun Phase IV or V tests on a weekday, first run `EXEC pkg_rule_clock.set_test_date(DATE '2026-12-12')` (a Saturday) in the same session.

## 6. PL/SQL, triggers and security (Phase V and VI)

| Type | Objects | Task solved |
|---|---|---|
| Functions | `fn_get_param`, `fn_fine_balance`, `fn_calc_late_surcharge`, `fn_is_repeat_offender`, `fn_channel_is_active` | read rules from SYSTEM_PARAMETER, balance owed, late fee, repeat offender (3 citations in 12 months), channel open |
| Procedures | `prc_issue_fine`, `prc_record_payment`, `prc_apply_late_surcharges` (explicit cursor, BULK COLLECT), `prc_reverse_payment` (savepoint), `prc_driver_account` | issue a fine, record a payment (FOR UPDATE lock, overpayment check), nightly overdue batch, cancel a payment, driver account |
| Package | `pkg_fine_service` (`pay_fine`, `issue_fines_for_stop`, `fine_summary`, error codes, user exceptions) | the only door used by the clerk role and the app; one transaction per payment |
| Analytics | 5 window-function scripts (RANK, running SUM, LAG, RATIO_TO_REPORT/NTILE, DENSE_RANK) | revenue by charge, collections over time, daily citations, unit share, driver debt |
| Rule | `fn_dml_restriction`, `pkg_rule_clock`, table HOLIDAYS | changes allowed only on Saturday/Sunday that is not a public holiday (current and next month) |
| Triggers | `trg_payment_compound`, `trg_fine_compound` (compound), `trg_driver/vehicle/stop/violation_dml_rule`, `trg_holidays_row` | apply the rule, block overpayment without a mutating-table error, write the audit log |
| Audit | `prc_log_audit` (AUTONOMOUS_TRANSACTION), table AUDIT_LOG | every attempt saved as ALLOWED or DENIED with user, date, table, operation and message, even when the change is rolled back |
| Security | role `traffic_clerk_role`, user `honore_clerk`; `fn_count_fines_by_status` (bind variable), `fn_count_rows` (DBMS_ASSERT + whitelist) | least privilege (2 views + package only), SQL injection blocked |

Results: 48 of 48 Phase V tests PASS; Phase VI weekday, holiday, overpayment, clerk and injection tests give the expected result ([docs/phase6_report.pdf](docs/phase6_report.pdf), TKPROF output in `trace/`). Evidence screenshots, each showing the PDB name, are in `screenshots/`.

## 7. Innovation (Phase VII)

**Option: User interface.** A Streamlit web app (Python 3.15, python-oracledb thin mode) connected live to the PDB. The clerk logs in as `honore_clerk`, sees a dashboard (fines by status, money still to collect), finds a fine, and records a payment: the app calls `pkg_fine_service.pay_fine`. The app has no INSERT or UPDATE of its own, so the weekday/holiday trigger, the overpayment check and the audit log still apply. The clerk cannot open the audit log (Oracle returns ORA-00942); the admin can.

Details, how to connect and screenshots: [innovation/README.md](innovation/README.md).

## 8. Data pipeline

![Data pipeline](docs/pipeline/data_pipeline.png)

- **Diagram link (opens in draw.io, editable at any time):** [open and edit the data pipeline](https://app.diagrams.net/?title=data_pipeline.drawio#Uhttps%3A%2F%2Fraw.githubusercontent.com%2FNGOGA-Honore%2Fhonore_29693_trafficFines%2Fmain%2Fdocs%2Fpipeline%2Fdata_pipeline.drawio)
- **View-only link:** [view the data pipeline](https://viewer.diagrams.net/?highlight=0000ff&edit=_blank&layers=1&nav=1&title=data_pipeline.drawio#Uhttps%3A%2F%2Fraw.githubusercontent.com%2FNGOGA-Honore%2Fhonore_29693_trafficFines%2Fmain%2Fdocs%2Fpipeline%2Fdata_pipeline.drawio)
- **Source file:** [docs/pipeline/data_pipeline.drawio](docs/pipeline/data_pipeline.drawio)

1. **Source**: OpenML 42132 (CC0), first 5,152 rows in `data/raw/`.
2. **Quality and design**: 21 checks counted in the dataset card; UNF to 3NF; ERD and data dictionary.
3. **Database**: PDB `wed_29693_honore_traffic_db`, user `honore_admin`, tablespaces `traffic_data`, `traffic_idx`, `traffic_temp`.
4. **Cleaning and loading**: ARFF to CSV (`data/scripts/arff_to_csv.py`), SQL*Loader into `stg_traffic_raw`, `06_clean.sql` (trim, dates, flags, remove 15 duplicate rows), load the 12 tables.
5. **Business logic**: procedures, functions, package, cursors, window functions.
6. **Rules, security, auditing**: triggers allow or deny, AUDIT_LOG records both.
7. **Innovation**: Streamlit app reads the views and calls the package as the clerk.
8. **Final results**: dashboard, fine search, payment receipt, clear DENIED messages, audit log for the supervisor.

## 9. Challenges and how I solved them

| Challenge | Solution |
|---|---|
| The county portal returned 403 Forbidden from my network | Used the OpenML copy of the same data (CC0) and documented it in the dataset card |
| The full file is 665 MB, too big for GitHub | Kept the first 5,152 rows unchanged, with the SHA-256 of the file |
| The data has no driver, fine or payment | Built driver/vehicle keys from attributes; fine schedule and payments are designed and labelled as designed |
| 64 of 260 charge codes have several wordings; 16 duplicate tickets; 251 rows with zero GPS | Cleaning rules in `06_clean.sql` (one wording per code, duplicates removed, zero GPS set to NULL) |
| Checking overpayment in a PAYMENT trigger caused a mutating-table risk | Kept a running total `FINE.amount_paid` and used compound triggers |
| A DENIED attempt is rolled back, so its audit row disappeared | `prc_log_audit` runs as an AUTONOMOUS_TRANSACTION |
| The weekday rule blocked my own tests | `pkg_rule_clock.set_test_date` (session only, admin only; the clerk has no privilege on it) |
| `CREATE TABLE AS SELECT` created a `SYS_C` constraint name | `06_clean.sql` renames it to `nn_stg_traffic_clean_load_row_no`; SYS_C count is now 0 |
| SQL Developer stopped showing output after a failed CONNECT in the security test | New worksheet with `SET TERMOUT ON` |
| OneDrive sync errors on the Desktop folder; EM Express blank in Chrome | Worked from a local folder; used Microsoft Edge for EM Express |

## 10. Future work

1. Load the full 1.5 million rows and partition FINE and PAYMENT by date, so reports stay fast.
2. Replace the designed fine schedule with the official Rwanda National Police schedule and deadline (to confirm: 3 or 30 days), so amounts match real life.
3. A `DBMS_SCHEDULER` job that runs `prc_apply_late_surcharges` every night and sends SMS or e-mail reminders before the due date, so fewer fines become overdue.
4. Add the officer screen in the app (record a violation through `prc_issue_fine`) and a supervisor screen for repeat offenders.
5. Turn on ARCHIVELOG with RMAN backups, and serve the app over HTTPS with a connection pool for many users.

## 11. Repository structure

```
honore_29693_trafficFines/
|-- README.md
|-- data/            raw/ (5,152-row ARFF), staging/ (CSV), scripts/, dataset_card.md
|-- docs/            research/, proposal/, business_process/, design/ (normalization, ERD, data dictionary),
|                    pipeline/ (data_pipeline.png), presentation/ (final .pptx), phase6_report.pdf
|-- database/        setup/ (01_create_pdb ... 06_em_express), ddl/, dml/, run_phase4/5/6.sql
|-- plsql/           functions/, procedures/, packages/, analytics/, triggers/
|-- queries/         q01-q05 (joins, GROUP BY, subqueries, views, explain plan), audit_queries.sql
|-- tests/           phase4/, phase5/, phase6/ test scripts, results/
|-- trace/           SQL Trace script and TKPROF output
|-- innovation/      app.py, requirements.txt, README.md, screenshots/
`-- screenshots/     phase3/ ... phase7/ evidence (PDB name visible)
```

### Phase folders

Each phase was also submitted as its own folder:

- [phase0_honore_29693_trafficFines](phase0_honore_29693_trafficFines/) – Phase 0
- [Phase1_honore_29693_trafficFines](Phase1_honore_29693_trafficFines/) – Phase I, Business Process Modeling
- [Phase2_honore_29693_trafficFines](Phase2_honore_29693_trafficFines/) – Phase II, Data Sourcing and Normalization
- [Phase3_honore_29693_trafficFines](Phase3_honore_29693_trafficFines/) – Phase III, Database Creation
- [Phase4_honore_29693_trafficFines](Phase4_honore_29693_trafficFines/) – Phase IV, Tables and Data Loading
- [Phase5_honore_29693_trafficFines](Phase5_honore_29693_trafficFines/) – Phase V, PL/SQL Development
- [Phase6_honore_29693_trafficFines](Phase6_honore_29693_trafficFines/) – Phase VI, Advanced Programming and Auditing

Phase VII is the final structure at the root of the repository.

## 12. References

IremboGov. (n.d.). *How to check and pay for traffic fines* [Support article]. https://support.irembo.gov.rw/en/support/solutions/articles/47001246549-how-to-check-and-pay-for-traffic-fines

Montgomery County of Maryland. (2026). *Traffic violations* [Data set]. https://data.montgomerycountymd.gov/d/4mse-ku6q

Ntirenganya, E. (2026, January 13). Rwanda: How new point-based system could reshape driver behaviour. *The New Times* (via AllAfrica). https://allafrica.com/stories/202601130545.html

OpenML. (2019). *Traffic_violations* (Dataset 42132) [Data set]. https://www.openml.org/d/42132

Oracle. (2026). Overview of triggers. In *Database PL/SQL language reference, Release 19*. https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/overview-triggers.html

Oracle. (2026). *python-oracledb documentation*. https://python-oracledb.readthedocs.io/

Rwanda National Police. (n.d.). *Traffic fines* [Web page]. https://police.gov.rw/services/infringement-notices/traffic-fines/

Snowflake Inc. (2026). *Streamlit documentation*. https://docs.streamlit.io/

Srikanth, S., Sadaria, A., Bhatia, H., Gupta, K., Jain, P., & Kumaraguru, P. (2020). *Don't cross that stop line: Characterizing traffic violations in metropolitan cities* (arXiv:1909.08106) [Preprint]. https://arxiv.org/abs/1909.08106
