# Phase III in Oracle SQL Developer: step by step

Student: NGOGA Honore, ID 29693 · Project: TrafficFineTrack

## Before you start

1. **Group name:** already set to `wed`. Your PDB is `wed_29693_honore_traffic_db`.
2. **Know your Oracle version.** Later you can run `SELECT banner FROM v$version;`. EM Express (Task 5) is available in 12c to 19c and in Oracle XE 21c.
3. **Know the service name of your container database (CDB):** usually `ORCL` (Oracle 19c) or `XE` (Oracle XE). It is not your PDB name.

## A. Create the SYS connection (once)

1. In SQL Developer click the green **+** (New Connection).
2. Fill in:
   - **Name:** `cdb_sys`
   - **Username:** `sys`
   - **Password:** the SYS password you set when you installed Oracle (on a lab server, the one your instructor gave)
   - **Role:** `SYSDBA`
   - **Hostname:** `localhost`  **Port:** `1521`
   - **Service name:** `ORCL` or `XE` (the CDB service)
3. Click **Test**. The status should say **Success**. Then click **Connect**.

## B. Run scripts 01, 02, 03, 04 and 06 with `cdb_sys`

For each script, in this order: `01_create_pdb.sql`, `02_create_user.sql`, `03_tablespaces.sql`, `04_archive_log.sql`, `06_em_express.sql`:

1. **File > Open**, choose the script. Make sure the connection shown at the top right of the editor is `cdb_sys`.
2. Press **F5** (Run Script), **not** Ctrl+Enter. F5 runs the whole file.
3. Read the **Script Output** tab. There must be no red ORA- errors.
4. Take the screenshot listed in `screenshots/README.md`. Each one must show the PDB name.

Notes for 01: wait a few seconds after it finishes before connecting to the new PDB, so the listener registers its service.
Notes for 04: it only **shows** the archive log mode. Do not run the enable steps on the shared lab server.

## C. Create the connection for your admin user (Task 2 evidence)

1. Click **+** again and fill in:
   - **Name:** `pdb_honore_admin`
   - **Username:** `honore_admin`   **Password:** `<your_password>`
   - **Role:** default
   - **Hostname:** `localhost`  **Port:** `1521`
   - **Service name:** your PDB name, `wed_29693_honore_traffic_db`
2. Click **Test**: it must say **Success**. Take a screenshot of this window (it shows the PDB name and the user), then click **Connect**.
3. In a new SQL worksheet on this connection, run `SHOW USER` and `SHOW CON_NAME`, or:
   ```sql
   SELECT SYS_CONTEXT('USERENV','SESSION_USER') AS connected_user,
          SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name
   FROM dual;
   ```
   Take a screenshot of the result: this is the Task 2 proof.

## D. Run the verification script (Task 6)

1. Open `05_verify.sql`, choose any connection, and press **F5**.
2. The script connects as `honore_admin` itself. If SQL Developer refuses the `CONNECT` line, run the script with the `pdb_honore_admin` connection selected and delete the `CONNECT` line.
3. The output is saved to `05_verify_output.txt`. Screenshot the Script Output. The first query prints the PDB name, user, and date and time.

## E. Task 5: EM Express or the DBA panel

**If EM Express is available (12c to 19c, and Oracle XE 21c):**
1. Make sure script `06_em_express.sql` ran without errors.
2. Open https://localhost:5593/em in a browser. Accept the certificate warning.
3. Log in with `honore_admin` / `<your_password>`, leaving the container name empty.
4. Screenshot the home page and the **Storage > Tablespaces** page.

**If EM Express does not open on your version:** use the DBA panel.
1. In SQL Developer choose **View > DBA**.
2. Click the green **+** in the DBA panel and choose the connection `pdb_honore_admin`.
3. Expand the connection: **Storage > Tablespaces**.
4. Screenshot the list showing `TRAFFIC_DATA`, `TRAFFIC_IDX` and `TRAFFIC_TEMP`, with the connection name and PDB visible.

## F. Push to GitHub

Copy `database/` and `screenshots/` into your repository `honore_29693_trafficFines`, commit and push.

## Common problems

| Problem | What to do |
|---|---|
| ORA-20001 or ORA-20002 in script 01 | The PDB name line was edited by mistake: it must read `wed_29693_honore_traffic_db` (lowercase, at most 30 characters) |
| ORA-01031 insufficient privileges | The connection is not SYSDBA. Check the Role on `cdb_sys` |
| ORA-65005 or ORA-01119 in script 01 | Oracle cannot create the new folder. Follow the manual `FILE_NAME_CONVERT` comment at the end of script 01 |
| ORA-28003 in script 02 | The server enforces a password rule. See the comment in script 02 |
| "Substitution variable" pop-up | The `DEFINE pdb_name` line at the top was removed or edited by mistake. Restore it |
| Connection to the PDB fails with ORA-12514 | Wait a few seconds after script 01, check the service name is exactly your PDB name, and check the PDB is open (`SELECT name, open_mode FROM v$pdbs;` on `cdb_sys`) |
