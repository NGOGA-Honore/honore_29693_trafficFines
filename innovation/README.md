# Innovation: TrafficFineTrack payment desk (Streamlit)

NGOGA Honore | 29693 | group wed | TrafficFineTrack | PDB `wed_29693_honore_traffic_db`

## What it does

Option chosen in Phase 0: **User interface**. A small web app where a clerk:

1. sees a **dashboard**: fines by status, open fines, money still to collect, open balance by severity, and a **repeat-offender alert list** (drivers with 3 or more citations in 12 months, with their open balance);
2. **finds a fine** by fine ID or driver ID;
3. **records a payment**: the app calls the PL/SQL procedure `pkg_fine_service.pay_fine`;
4. opens the **audit log** (only the admin can; Oracle blocks the clerk).

On every page a **"Is today allowed?" banner** shows, in green or red, whether changes are allowed today (weekend, not a public holiday) and why not.

The app only shows data and sends input to PL/SQL. The business rules stay in the database:

| Rule | Where it is enforced |
|---|---|
| amount > 0, channel active, fine not already paid, no overpayment | `prc_record_payment` (called by `pkg_fine_service.pay_fine`) |
| INSERT/UPDATE/DELETE only on Saturday or Sunday that is not a public holiday | Phase VI triggers + `fn_dml_restriction` |
| every attempt written as ALLOWED or DENIED in `AUDIT_LOG` | `prc_log_audit` (autonomous transaction), called by the triggers |
| repeat offender: 3 or more citations in 12 months (rules in `SYSTEM_PARAMETER`) | `fn_is_repeat_offender`, used in the view `vw_repeat_offenders` |
| today allowed or blocked (banner) | `fn_dml_restriction`, called by the app before any payment |
| the clerk can only read three views and run the package and two read-only functions | role `TRAFFIC_CLERK_ROLE` (Phase VI `07_security.sql`) |

So if the app tries to pay a fine on a weekday, the Phase VI trigger still denies it, and the DENIED row is in the audit log.

## Tool and versions

| Item | Version |
|---|---|
| Python | 3.15 on Windows (started with `py`) |
| Streamlit | 1.5x or newer (`requirements.txt`) |
| python-oracledb | 2.x or newer, **thin mode** (no Oracle Client install needed) |
| pandas | 2.x or newer |
| Oracle | Database 21c XE, PDB `wed_29693_honore_traffic_db` |

## Files

| File | What it is |
|---|---|
| `app.py` | the whole app (about 260 lines, commented) |
| `sql/01_dashboard_objects.sql` | creates `vw_repeat_offenders` and grants the clerk role SELECT on it and EXECUTE on `fn_dml_restriction` (run once as `honore_admin`) |
| `requirements.txt` | Python packages |
| `install_requirements.bat` | double-click once: installs the packages |
| `run_app.bat` | double-click: starts the app on http://localhost:8501 |
| `screenshots/` | the app running on my PDB |

## How to connect it to the PDB

The PDB must be open and the Phase IV, V and VI scripts installed (the clerk user is created by Phase VI `07_security.sql`). Then run `sql/01_dashboard_objects.sql` once as `honore_admin`.

1. Double-click `install_requirements.bat` (only the first time).
2. Double-click `run_app.bat`. Leave the black window open.
3. Open **http://localhost:8501** in a browser.
4. In the sidebar type:
   - Database user: `honore_clerk` (normal work) or `honore_admin` (supervisor, can read the audit log)
   - Password: `<your_password>`
   - Connect string: `localhost:1521/wed_29693_honore_traffic_db`
5. Click **Connect**. The sidebar shows the PDB name and the user.

Command line instead of the .bat files:

```
cd innovation
py -m pip install -r requirements.txt
py -m streamlit run app.py
```

## How it is kept safe

- **No password in the code or in GitHub.** The password is typed in the login form (hidden field) and kept only in memory for the browser session.
- **Least privilege.** The clerk account has only `CREATE SESSION` and `TRAFFIC_CLERK_ROLE` (SELECT on `vw_open_fines`, `vw_fine_details` and `vw_repeat_offenders`, EXECUTE on `pkg_fine_service`, `fn_count_fines_by_status` and `fn_dml_restriction`). It cannot touch the tables directly, cannot read `AUDIT_LOG`, and cannot run `pkg_rule_clock`, so it cannot fake the date.
- **Bind variables.** Every query uses `:name` placeholders (`query()` in `app.py`). Typing `1 OR 1=1` in the search box finds 0 rows; it is only a value, never SQL.
- **Rules cannot be bypassed.** The app has no INSERT or UPDATE of its own. The only change it makes is through `pay_fine`, and the triggers fire for every session, also the admin's.
- **Admin test date.** For the demo on a weekend, the admin sidebar has "rule test date" (calls `pkg_rule_clock.set_test_date`, only for that session). The clerk does not see it and has no privilege on the package.

## Demo script (live, about 3 minutes)

1. Run `run_app.bat`, open http://localhost:8501, log in as `honore_clerk`. Show the PDB name in the sidebar.
2. Point at the green/red banner: today's rule comes from `fn_dml_restriction`. Dashboard: fines by status, money to collect, and the repeat-offender alerts (from `fn_is_repeat_offender`).
3. Find a fine: type a fine ID; then type `1 OR 1=1` and show 0 rows (bind variables).
4. Record a payment of 1,000 RWF on an open fine: green message with the new payment ID and balance (on a weekend). On a weekday: red **DENIED** message from the trigger.
5. Pay more than the balance: red "Overpayment refused". Choose channel CASH: "channel is closed".
6. Audit log as clerk: Oracle refuses (ORA-00942). Disconnect, log in as `honore_admin`, open Audit log, filter DENIED: the denied attempts with user, date, table, operation and result.

## Screenshots

See `screenshots/` (each one shows the PDB name `WED_29693_HONORE_TRAFFIC_DB` and the user in the sidebar).
