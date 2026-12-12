# Phase V: PL/SQL development, design answers

NGOGA Honore, ID 29693, group wed. Project: TrafficFineTrack. Course: INSY 8311.

## Objects (run order = file numbers, see `run_phase5.sql`)

| Kind | Object | Parameters | Business task |
|---|---|---|---|
| Function (lookup) | fn_get_param | IN name | Reads a business rule from SYSTEM_PARAMETER |
| Function (calculation) | fn_fine_balance | IN fine id | Amount still owed: amount + surcharge - paid |
| Function (calculation) | fn_calc_late_surcharge | IN fine id, IN as-of date | Late fee a fine should carry on a date |
| Function (validation) | fn_is_repeat_offender | IN driver id, IN as-of date | Y if the driver has 3+ citations in 12 months (designed rule) |
| Function (validation/lookup) | fn_channel_is_active | IN channel code | Y/N for a channel, error if unknown |
| Procedure | prc_issue_fine | IN violation, IN issue date, **OUT** fine id | Issues the fine of a citation |
| Procedure | prc_record_payment | IN fine, IN channel, IN amount, IN date, **OUT** payment id, **OUT** balance | Records a payment with all checks |
| Procedure | prc_apply_late_surcharges | IN as-of date, **IN OUT** counter | Batch job: **explicit cursor + BULK COLLECT + FORALL** |
| Procedure | prc_reverse_payment | IN payment id, **OUT** balance | Cancels a payment entered by mistake (SAVEPOINT) |
| Procedure | prc_driver_account | IN driver, IN date, **OUT** open fines, **OUT** balance, **OUT** repeat flag | Account view for cashier and officer |
| Package | pkg_fine_service | pay_fine, issue_fines_for_stop, fine_summary. Private: friendly_message, stop_exists | The only entry point for the app and the clerk role |
| Analytics | plsql/analytics/01 to 05 | none | RANK/DENSE_RANK, running SUM, LAG/LEAD, RATIO_TO_REPORT/NTILE/ROW_NUMBER, FIRST_VALUE |

## Design questions

**1. Which business problem does each subprogram solve, and why in the database?**
Issuing a fine (prc_issue_fine) applies the fine schedule and the payment deadline. Recording a payment (prc_record_payment, pkg_fine_service.pay_fine) refuses overpayment, a closed channel, and payment on a fine that is already paid. The surcharge job (prc_apply_late_surcharges) adds the late fee to unpaid fines after the due date. Reversing a payment corrects cashier mistakes. The account procedure and the repeat-offender function support decisions by the officer and the cashier. This logic lives in the database because many programs will touch the same data: the Streamlit app, SQL Developer, and later a mobile money callback. If the rules were in the app, a second program could skip them. In the database they run for every caller, and they run next to the data with no network trips.

**2. How does the code keep working if a column type or size changes?**
Every variable and parameter is declared with `%TYPE` (for example `fine.fine_id%TYPE`) or `%ROWTYPE` (`v_fine fine%ROWTYPE` in prc_record_payment). If `amount` becomes NUMBER(12,2), the code adapts when it is recompiled. Oracle marks dependent objects INVALID and recompiles them on the next call.

**3. Which values may change, and how are they kept out of the code?**
The deadline (due_days 30), the late fee (10,000), the repeat-offender threshold (3) and window (12 months), and the fine schedule. They are rows in SYSTEM_PARAMETER and are read with `fn_get_param`. Changing the late fee is an UPDATE, not a code change. The only literals left are the fixed status codes (ISSUED, PAID...), which are part of the data model. Error codes are collected in the package specification (constants `c_err_...`).

**4. Which Oracle errors can each subprogram raise, and how are they made readable?**
Predefined exceptions are caught and translated: `NO_DATA_FOUND` (unknown fine, violation, payment or channel), `DUP_VAL_ON_INDEX` (second fine for a violation), `VALUE_ERROR` (a parameter that is not a number). User-defined exceptions (`e_overpayment`, `e_already_paid`, `e_bad_amount`, `e_closed_chan`, `e_not_citation`) are raised with `RAISE_APPLICATION_ERROR` and a sentence in plain English, with codes -20001 to -20017. `pkg_fine_service.e_overpayment` and `e_already_paid` are tied to their codes with `PRAGMA EXCEPTION_INIT`, so a caller can catch them by name (test K08). `pay_fine` never shows an ORA- code to the cashier. Its private function `friendly_message` turns any error into a sentence: our own message without the ORA- prefix, a constraint name, "another user is updating this fine" for a lock, or "contact the administrator".

| Code | Meaning |
|---|---|
| -20001 | business rule missing in SYSTEM_PARAMETER |
| -20002 | fine does not exist |
| -20003 / -20004 / -20005 | violation does not exist / is not a citation / already has a fine |
| -20006 | amount must be greater than zero |
| -20007 | channel unknown or closed |
| -20008 | fine already paid |
| -20009 | overpayment refused |
| -20010 | payment does not exist |
| -20011 | driver does not exist |
| -20012 | stop does not exist |
| -20013 | a required date is missing |
| -20014 | a parameter value is not a number |

**5. Where does each COMMIT happen?**
The building-block procedures (prc_issue_fine, prc_record_payment, prc_apply_late_surcharges, prc_reverse_payment) do **not** commit. The caller decides where the unit of work ends, so several calls can be combined into one transaction (for example two payments, test T01). The **package entry point `pay_fine` commits**, because it is what the app calls for one complete business action. It sets `SAVEPOINT sp_pay_fine` first and rolls back to it on any error. `issue_fines_for_stop` and `prc_reverse_payment` use savepoints so that a failure part-way undoes only their own work (tests T02 and P13).

**6. What does each window-function result tell us, and what decision follows?**
* 01 RANK by revenue per severity: in the test data, speeding (21-801.1) leads all charges and driving without a licence leads the serious ones. Decision: aim road-safety campaigns and checkpoints at these charges.
* 02 running total of collections: shows how fast money arrives after the stops and what share of the total due is collected. Decision: when to send reminders.
* 03 LAG/LEAD of daily citations: shows jumps from one day to the next. Decision: look for the cause (an operation, an event) and plan patrols.
* 04 RATIO_TO_REPORT and NTILE per unit: share of citations per district and top/middle/bottom groups. Decision: balance officers and equipment between units.
* 05 driver debt with SUM OVER PARTITION and FIRST_VALUE: who owes the most and since when. Decision: whom to contact first for recovery.
The actual numbers are in `outputs/analytics_*.txt` from the run on the PC.

**7. How do I prove every object compiled?**
Each script ends with `SHOW ERRORS`. `tests/05_test_report.sql` lists USER_OBJECTS with STATUS (all VALID) and counts USER_ERRORS (must be 0). The output is in `outputs/test_05_test_report.txt`.

**8. Naming convention.**
`fn_` functions, `prc_` procedures, `pkg_` packages, `c_` cursors (c_late_fines), `e_` exceptions, `p_` parameters, `v_` local variables, `g_` package globals, `t_` types, `sp_` savepoints, `c_err_` error constants. Tables are singular nouns. Constraints and indexes follow the Phase IV prefixes. A convention matters because a reader sees at once what a name is (parameter or column, local or global). It also avoids name clashes, for example a parameter named like a column inside SQL, and it makes the defence easier.

## Testing

* `tests/00_test_setup.sql` creates TEST_RESULT and `prc_record_test`. Each test saves its input, expected result, actual result and PASS/FAIL. The procedure is an autonomous transaction, so the test row is kept even when the test data is rolled back.
* 01 functions (18 tests), 02 procedures (19), 03 package (9), 04 transactions (2). Each subprogram has NORMAL, EDGE and INVALID cases. Edges include the due date itself (no surcharge), paying exactly the balance, running the batch twice, lower case and spaces in input, and a closed channel.
* Proof that a failed transaction leaves data unchanged: T01 makes two payments where the second fails. After ROLLBACK TO SAVEPOINT, the payment count and the paid total equal the values before. T02 runs issue_fines_for_stop where the first fine succeeds and a later one fails: the fine count is unchanged.
* `05_test_report.sql` prints every test with expected vs actual. Test run: 48 tests, 48 PASS. Check `outputs/test_05_test_report.txt` from your PC.
* All test data changes are rolled back, except K09: pay_fine commits on purpose, so the test reverses that payment and commits again.
