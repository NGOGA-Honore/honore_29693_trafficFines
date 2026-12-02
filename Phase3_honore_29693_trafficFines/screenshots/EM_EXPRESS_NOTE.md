# Task 5: Enterprise Manager Express (note)

Student: NGOGA Honore, ID 29693 · PDB: `wed_29693_honore_traffic_db` · User: `honore_admin`

What was done and where it is shown:

1. The HTTPS port for my PDB was set to **5593** (55 plus the last two digits, 93, of student ID 29693) with `DBMS_XDB_CONFIG.SETHTTPSPORT`. The query output shows `HTTPS_PORT = 5593` after `SHOW CON_NAME` returned my PDB: `06_em_express_port_set.png`.
2. EM Express answers on that port: the login page at `https://localhost:5593/em` is in `06_em_express_login_page.png`.
3. Login as `honore_admin`: `06_em_express_login_filled.png`. The login was accepted and the EM Express page opened at `/em/shell`: `06_em_express_logged_in.png`.
4. **The tablespaces page**: `06_em_express_tablespaces.png` shows the container `XE / WED_29693_HONORE_TRAFFIC_DB`, the logged-in user `honore_admin`, and the tablespaces `TRAFFIC_DATA` (100 MB), `TRAFFIC_IDX` (50 MB) and `TRAFFIC_TEMP` (50 MB), all with autoextend on and their files in the folder of my PDB.

About the "Max Size" column: EM Express displays `UNLIMITED` for every tablespace. The per-file limits that I set (`MAXSIZE 1G`, `500M` and `500M`) are shown by the `dba_data_files` and `dba_temp_files` query in `05_verify_2.png` (max 1024, 500 and 500 MB) and by the SQL Developer DBA panel in `06_dba_panel_tablespaces.png`.
