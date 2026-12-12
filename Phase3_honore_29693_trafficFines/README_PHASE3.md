# Phase III: Database (PDB) Creation

**Student:** NGOGA Honore · **ID:** 29693 · **Group:** wed · **Course:** INSY 8311, Database Development with PL/SQL · **Instructor:** Eric Maniraguha
**Project:** TrafficFineTrack (repository `honore_29693_trafficFines`)

## Contents

| File | Task | Run as |
|---|---|---|
| `database/setup/01_create_pdb.sql` | 1. Create the PDB, open it, save its state | SYS AS SYSDBA, in the CDB |
| `database/setup/02_create_user.sql` | 2. Create `honore_admin` (password `<your_password>`), grant DBA inside the PDB | SYS AS SYSDBA |
| `database/setup/03_tablespaces.sql` | 3. Tablespaces `traffic_data`, `traffic_idx`, `traffic_temp`; defaults and quotas of the admin user | SYS AS SYSDBA |
| `database/setup/04_archive_log.sql` | 4. Show the archive log mode, the CDB-vs-PDB explanation, the local-only steps to enable ARCHIVELOG | SYS AS SYSDBA |
| `database/setup/05_verify.sql` | 6. Verification queries, spooled to `05_verify_output.txt` | connects as `honore_admin` |
| `database/setup/06_em_express.sql` | 5. HTTPS port 5593 for EM Express | SYS AS SYSDBA |
| `run_all.sql` | Helper: runs the six scripts in the right order | SYS AS SYSDBA |
| `screenshots/README.md` | The screenshots to take | |
| `SQL_DEVELOPER_GUIDE.md` | Step-by-step in SQL Developer | |
| `SUBMISSION_CHECKLIST.md` | What to tick before you push | |

## Names used

| Item | Value |
|---|---|
| PDB | `wed_29693_honore_traffic_db` (27 characters) |
| Admin user | `honore_admin`, password `<your_password>` (typed at run time, not stored in GitHub) |
| Tablespaces | `traffic_data` 100M, `traffic_idx` 50M, `traffic_temp` 50M |
| EM Express | https://localhost:5593/em (last two digits of 29693 are 93) |

## Run everything (SQL*Plus, one command)

Open PowerShell in the folder that contains `database` and run:

```
sqlplus / as sysdba @run_all.sql
```

Or run the scripts one by one in SQL Developer: see `SQL_DEVELOPER_GUIDE.md`.

Script 04 only shows the archive log mode. The steps that enable ARCHIVELOG are commented out; run them only on your own computer, never on the shared lab server.

## If something fails

| Message | Cause and fix |
|---|---|
| `ORA-65005` or `ORA-01119` in script 01 | Oracle cannot create the folder for the new files; follow the manual `FILE_NAME_CONVERT` comment at the end of script 01 |
| `ORA-65012` (already exists) in script 01 | The PDB was already created; skip 01 and continue with 02 |
| `ORA-28003` in script 02 | The server enforces a password rule; see the comment in script 02 |
| `ORA-12514` when connecting to the PDB | Wait a few seconds after script 01, check the PDB is open (`SELECT name, open_mode FROM v$pdbs;`) |
| The EM Express page does not open | Check the port with script 06 and that the PDB is open. If EM Express is not available on your Oracle edition, use the SQL Developer DBA panel (see the guide) |
