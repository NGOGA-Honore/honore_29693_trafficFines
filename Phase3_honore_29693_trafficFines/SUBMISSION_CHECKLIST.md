# Submission checklist: Phase III

Status: scripts ran on my own PC (Oracle XE 21c). Screenshots are in `screenshots/`. Optional extras that would make the evidence stronger are listed at the end.

Tick each line before you push to GitHub. Items marked (you) can only be done on your own Oracle.

## Scripts (database/setup/)
- [x] Group name `wed` is already set in all scripts (PDB `wed_29693_honore_traffic_db`).
- [ ] (you) Scripts 01, 02, 03, 04, 06 and 05 ran in that order with no ORA- errors.
- [ ] Every script starts with the header (name, student ID, group, project).
- [ ] The PDB name is lowercase, starts with a letter and has at most 30 characters.

## Evidence (screenshots/)
- [ ] (you) The 8 screenshots listed in `screenshots/README.md`, each showing the PDB name, and the date and time where possible.
- [ ] (you) `05_verify_output.txt` copied into `screenshots/`.
- [ ] (you) If your Oracle is 21c or later, the tablespaces screenshots come from the SQL Developer DBA panel.

## Task 4 (archive logging)
- [ ] The CDB-vs-PDB explanation (5 lines) is in `04_archive_log.sql`: already included.
- [ ] (you) Only if this is your OWN local installation: run the commented ARCHIVELOG steps in SQL*Plus, then screenshot `log_mode = ARCHIVELOG`. On the shared lab server: do not run them.

## Push
- [ ] Copy `database/` and `screenshots/` into the repository `honore_29693_trafficFines`, commit and push.
- [ ] Check on github.com that all six scripts and the screenshots are there before the deadline announced in class.

## Optional extras (not required to submit)
- [ ] `05_verify_1.png`: the top of the verification output, with the `run_at` line (date and time) and the open PDB.
- [ ] `05_verify_output.txt`: the Script Output of script 05 saved as text.
- [ ] `04_archive_log_enabled.png`: ARCHIVELOG enabled on my own PC (steps are in `04_archive_log.sql`).
