# Screenshots (Phase III)

Machine: my own PC, Oracle Database 21c Express Edition. PDB: `wed_29693_honore_traffic_db`. Admin user: `honore_admin`.

| File | Task | What it shows |
|---|---|---|
| `00_oracle_check.png` | setup | Oracle version (21c Express), `CDB = YES`, connected to `CDB$ROOT` |
| `01_pdb_open_saved_state.png` | 1 | PDB `WED_29693_HONORE_TRAFFIC_DB` is `READ WRITE`, state saved as `OPEN` |
| `02_admin_user.png` | 2 | `HONORE_ADMIN` created inside the PDB, role `DBA` granted |
| `02_connection_test.png` | 2 | SQL Developer connection to the PDB as `honore_admin`: Status Success |
| `02_connection_as_admin.png` | 2 | `USER is "HONORE_ADMIN"` and `CON_NAME = WED_29693_HONORE_TRAFFIC_DB` |
| `03_tablespaces_created.png` | 3 | `TRAFFIC_IDX` and `TRAFFIC_TEMP` created, default `TRAFFIC_DATA`, temporary `TRAFFIC_TEMP` |
| `04_archive_log_mode.png` | 4 | `LOG_MODE = NOARCHIVELOG` (before enabling) and the PDB list |
| `05_verify_2.png` | 6 | Each tablespace: size 100/50/50 MB, autoextend YES, next 10 MB, max 1024/500/500 MB; archive log mode |
| `06_em_express_port_set.png` | 5 | HTTPS port 5593 set inside my PDB |
| `06_em_express_login_page.png` | 5 | EM Express login page at https://localhost:5593/em |
| `06_em_express_login_filled.png` | 5 | Login as `honore_admin` |
| `06_em_express_logged_in.png` | 5 | Logged in to EM Express |
| `06_em_express_tablespaces.png` | 5 | EM Express Tablespace page: container `XE / WED_29693_HONORE_TRAFFIC_DB`, user `honore_admin`, the three `TRAFFIC_` tablespaces |
| `06_dba_panel_tablespaces.png` | 5 | SQL Developer DBA panel, Tablespaces of `pdb_honore_admin` |

Notes:
- `EM_EXPRESS_NOTE.md` explains Task 5: the port, the login and the tablespaces page, and the Max Size column.
- Task 4: the archive log mode is shown in `04_archive_log_mode.png` and `05_verify_2.png` (`NOARCHIVELOG`). The explanation (5 lines) and the steps to enable ARCHIVELOG on a local installation are in `database/setup/04_archive_log.sql`.
