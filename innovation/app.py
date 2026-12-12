# ============================================================
# Name       : NGOGA Honore
# Student ID : 29693
# Group      : wed
# Project    : TrafficFineTrack
# Phase VII  : innovation/app.py
# Purpose    : Streamlit app (User interface option). A police officer
#              issues a fine; a clerk finds a fine and records a payment. The app only READS views and CALLS
#              PL/SQL (pkg_fine_service.pay_fine, prc_officer_issue_fine). All business rules (amount,
#              channel, overpayment, weekday/holiday rule, audit log) stay
#              in PL/SQL and triggers inside the PDB.
# Run        : streamlit run app.py
# Connects to: PDB wed_29693_honore_traffic_db (schema honore_admin)
# ============================================================
import datetime

import oracledb          # python-oracledb, thin mode: no Oracle client needed
import pandas as pd
import streamlit as st

APP_SCHEMA = "HONORE_ADMIN"                      # owner of the project objects
DEFAULT_DSN = "localhost:1521/wed_29693_honore_traffic_db"

st.set_page_config(page_title="TrafficFineTrack", layout="wide")


# ------------------------------------------------------------
# Connection helpers
# ------------------------------------------------------------
def connect(user, password, dsn):
    """Open one connection for this browser session.
    The password is typed in the sidebar; it is never written to a file."""
    conn = oracledb.connect(user=user, password=password, dsn=dsn)
    cur = conn.cursor()
    # The clerk owns no tables: point name resolution at the project schema.
    cur.execute("ALTER SESSION SET CURRENT_SCHEMA = " + APP_SCHEMA)
    return conn


def query(sql, params=None):
    """Run a SELECT with BIND variables (:name) and return a DataFrame.
    Values are never glued into the SQL text, so SQL injection cannot work."""
    cur = st.session_state.conn.cursor()
    cur.execute(sql, params or {})
    cols = [c[0] for c in cur.description]
    return pd.DataFrame(cur.fetchall(), columns=cols)


def ora_message(err):
    """Short readable text of an Oracle error."""
    return str(err.args[0].message if err.args else err).strip()


def session_info():
    return query(
        "SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user, "
        "TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS server_time FROM dual"
    ).iloc[0]


# ------------------------------------------------------------
# Sidebar: login
# ------------------------------------------------------------
st.sidebar.title("TrafficFineTrack")
st.sidebar.caption("NGOGA Honore | 29693 | group wed")

if "conn" not in st.session_state:
    with st.sidebar.form("login"):
        st.write("Connect to the PDB")
        user = st.text_input("Database user", value="honore_clerk")
        password = st.text_input("Password", type="password",
                                 placeholder="<your_password>")
        dsn = st.text_input("Connect string", value=DEFAULT_DSN)
        if st.form_submit_button("Connect"):
            try:
                st.session_state.conn = connect(user, password, dsn)
                st.rerun()
            except oracledb.Error as e:
                st.error("Connection refused: " + ora_message(e))
    st.title("TrafficFineTrack - fine payment desk")
    st.info("Log in from the sidebar. Police officer: honore_officer (issues "
            "fines). Clerk: honore_clerk (records payments). Admin: "
            "honore_admin (everything, including the audit log).")
    st.stop()

info = session_info()
st.sidebar.success(f"Connected\n\nPDB: {info.PDB_NAME}\n\nUser: {info.DB_USER}")
if st.sidebar.button("Disconnect"):
    st.session_state.conn.close()
    del st.session_state["conn"]
    st.rerun()

is_admin = info.DB_USER == APP_SCHEMA
# The role decides the pages. Oracle still checks every privilege itself.
roles = set(query("SELECT role FROM session_roles").ROLE)
is_officer = "TRAFFIC_OFFICER_ROLE" in roles
is_clerk = "TRAFFIC_CLERK_ROLE" in roles
role_name = ("Admin" if is_admin else "Police officer" if is_officer
             else "Clerk" if is_clerk else "Other user")
st.sidebar.info("Role: " + role_name)

# Admin only: a test date for the weekday rule (pkg_rule_clock). The clerk
# has no EXECUTE on pkg_rule_clock, so a clerk can never fake the date.
if is_admin:
    with st.sidebar.expander("Admin: rule test date"):
        test_day = st.date_input("Pretend today is", value=datetime.date.today())
        c1, c2 = st.columns(2)
        if c1.button("Set"):
            st.session_state.conn.cursor().callproc(
                "pkg_rule_clock.set_test_date",
                [datetime.datetime.combine(test_day, datetime.time())])
        if c2.button("Clear"):
            st.session_state.conn.cursor().callproc("pkg_rule_clock.clear_test_date")
        rule_day = st.session_state.conn.cursor().callfunc(
            "pkg_rule_clock.today", datetime.datetime)
        st.caption("Rule date now: " + rule_day.strftime("%Y-%m-%d (%A)"))

pages = ["Dashboard", "Find a fine"]
if is_admin or is_officer:
    pages.append("Issue a fine")
if is_admin or is_clerk:
    pages.append("Record a payment")
if is_admin:
    pages.append("Audit log")
page = st.sidebar.radio("Page", pages, key="page")

st.caption(f"PDB {info.PDB_NAME} | user {info.DB_USER} | server time {info.SERVER_TIME}")

# ------------------------------------------------------------
# "Is today allowed?" banner (Phase VI rule, checked by PL/SQL)
# fn_dml_restriction returns NULL when changes are allowed, otherwise
# the reason (weekday or public holiday). The app does not decide anything.
# ------------------------------------------------------------
try:
    reason = st.session_state.conn.cursor().callfunc("fn_dml_restriction", str)
    if reason is None:
        st.success("Today changes are ALLOWED: it is a weekend and not a public "
                   "holiday. Fines and payments can be recorded.")
    else:
        st.error("Today changes are BLOCKED: " + reason + ". Any new fine or payment "
                 "will be refused by the trigger and written to the audit log as DENIED.")
except oracledb.Error as e:
    st.warning("Could not check today's rule: " + ora_message(e))


# ------------------------------------------------------------
# Page 1: Dashboard
# ------------------------------------------------------------
if page == "Dashboard":
    st.title("Dashboard")
    cur = st.session_state.conn.cursor()
    statuses = ["ISSUED", "PARTPAID", "OVERDUE", "PAID"]
    cols = st.columns(len(statuses))
    counts = {}
    for col, s in zip(cols, statuses):
        # fn_count_fines_by_status uses a bind variable inside (Phase VI)
        counts[s] = cur.callfunc("fn_count_fines_by_status", int, [s])
        col.metric(f"Fines {s}", f"{counts[s]:,}")

    open_df = query("SELECT COUNT(*) AS open_fines, NVL(SUM(balance),0) AS balance "
                    "FROM vw_open_fines")
    c1, c2 = st.columns(2)
    c1.metric("Open fines", f"{int(open_df.OPEN_FINES[0]):,}")
    c2.metric("Money still to collect (RWF)", f"{int(open_df.BALANCE[0]):,}")


    st.subheader("Open balance by severity")
    sev = query("SELECT severity, COUNT(*) AS fines, SUM(balance) AS balance "
                "FROM vw_open_fines GROUP BY severity ORDER BY severity")
    st.dataframe(sev, hide_index=True)

    st.subheader("Fines by status")
    st.bar_chart(pd.DataFrame({"fines": counts}))

    # Repeat-offender alert list (Phase V function fn_is_repeat_offender,
    # used inside the view vw_repeat_offenders)
    st.subheader("Repeat-offender alerts")
    rep = query("SELECT driver_id, driver_state, citations, "
                "TO_CHAR(last_stop_date,'YYYY-MM-DD') AS last_stop_date, "
                "open_fines, open_balance FROM vw_repeat_offenders "
                "ORDER BY open_balance DESC, citations DESC")
    r1, r2 = st.columns(2)
    r1.metric("Repeat offenders", f"{len(rep):,}")
    r2.metric("Their open balance (RWF)", f"{int(rep.OPEN_BALANCE.sum()):,}")
    st.caption("A driver is a repeat offender with 3 or more citations in the "
               "12 months before the data date (rules in SYSTEM_PARAMETER, "
               "checked by fn_is_repeat_offender).")
    st.dataframe(rep.head(20), hide_index=True)


# ------------------------------------------------------------
# Page 2: Find a fine (bind variables)
# ------------------------------------------------------------
elif page == "Find a fine":
    st.title("Find a fine")
    how = st.radio("Search by", ["Fine ID", "Driver ID"], horizontal=True)
    text = st.text_input("Value", placeholder="for example 1201")
    if text:
        if not text.strip().isdigit():
            # The input is still sent as a bind value; Oracle compares it as
            # text, so an attack like  1 OR 1=1  just finds nothing.
            st.warning("Only digits are expected. The value is passed as a bind "
                       "variable, so it cannot change the SQL.")
        col = "fine_id" if how == "Fine ID" else "driver_id"
        df = query(
            f"SELECT fine_id, status_code, charge_code, severity, stop_date, "
            f"location_text, make, total_due, amount_paid, balance, due_date, "
            f"driver_id FROM vw_fine_details WHERE TO_CHAR({col}) = :v "
            f"ORDER BY fine_id FETCH FIRST 50 ROWS ONLY",
            {"v": text.strip()})
        st.write(f"{len(df)} row(s) found")
        st.dataframe(df, hide_index=True)

# ------------------------------------------------------------
# Page 3: Issue a fine (police officer and admin; calls PL/SQL)
# ------------------------------------------------------------
elif page == "Issue a fine":
    st.title("Issue a fine")
    st.write("The officer stops a vehicle and cites one charge. The app calls "
             "**prc_officer_issue_fine**: it records the stop and the citation "
             "and issues the fine through prc_issue_fine (amount from the fine "
             "schedule, due date from the due_days rule), in one transaction.")
    veh_text = st.text_input("Vehicle ID (plate number in the dataset)",
                             placeholder="for example 2226")
    veh = None
    if veh_text:
        vdf = query("SELECT vehicle_id, driver_id, driver_state, reg_state, make, "
                    "model, color, model_year FROM vw_officer_vehicles "
                    "WHERE TO_CHAR(vehicle_id) = :v", {"v": veh_text.strip()})
        if vdf.empty:
            st.error("No vehicle with this ID.")
        else:
            veh = vdf.iloc[0]
            st.dataframe(vdf, hide_index=True)
            rep = query("SELECT citations, open_fines, open_balance "
                        "FROM vw_repeat_offenders WHERE driver_id = :d",
                        {"d": int(veh.DRIVER_ID)})
            if not rep.empty:
                st.warning(f"Repeat offender: driver {int(veh.DRIVER_ID)} has "
                           f"{int(rep.CITATIONS[0])} citations and "
                           f"{int(rep.OPEN_FINES[0])} open fines "
                           f"({int(rep.OPEN_BALANCE[0]):,} RWF unpaid).")
    charges = query("SELECT charge_code, severity, base_fine, description "
                    "FROM violation_type ORDER BY severity, charge_code")
    units = query("SELECT unit_id, unit_name FROM agency_unit ORDER BY unit_id")
    charge_label = {r.CHARGE_CODE: f"{r.CHARGE_CODE} | {r.SEVERITY} | "
                    f"{int(r.BASE_FINE):,} RWF | {r.DESCRIPTION[:60]}"
                    for r in charges.itertuples()}
    unit_label = {r.UNIT_ID: r.UNIT_NAME for r in units.itertuples()}
    with st.form("issue"):
        charge = st.selectbox("Charge", list(charge_label),
                              format_func=charge_label.get)
        unit = st.selectbox("Police unit", list(unit_label),
                            format_func=unit_label.get)
        location = st.text_input("Location of the stop", placeholder="for example KN 3 Rd, Kigali")
        submitted = st.form_submit_button("Issue fine", disabled=veh is None)
    if submitted and veh is not None:
        cur = st.session_state.conn.cursor()
        p_stop, p_viol, p_fine, p_msg = (cur.var(int), cur.var(int),
                                         cur.var(int), cur.var(str))
        try:
            cur.callproc("prc_officer_issue_fine",
                         [int(veh.VEHICLE_ID), charge, int(unit), location,
                          p_stop, p_viol, p_fine, p_msg])
            st.success(p_msg.getvalue())
            df = query("SELECT fine_id, status_code, charge_code, severity, "
                       "stop_date, location_text, total_due, balance, due_date, "
                       "driver_id FROM vw_fine_details WHERE fine_id = :f",
                       {"f": p_fine.getvalue()})
            st.write("New fine:")
            st.dataframe(df, hide_index=True)
        except oracledb.Error as e:
            st.error(ora_message(e))


# ------------------------------------------------------------
# Page 4: Record a payment (calls PL/SQL)
# ------------------------------------------------------------
elif page == "Record a payment":
    st.title("Record a payment")
    st.write("The app calls **pkg_fine_service.pay_fine**. The procedure checks "
             "the amount, the channel, overpayment and paid fines; the triggers "
             "check the weekday/holiday rule and write the audit log.")
    with st.form("pay"):
        fine_id = st.number_input("Fine ID", min_value=1, step=1, value=1)
        channel = st.selectbox("Channel", ["MOMO", "CARD", "BANK", "CASH"])
        amount = st.number_input("Amount (RWF)", min_value=0, step=1000, value=5000)
        submitted = st.form_submit_button("Pay")
    if submitted:
        cur = st.session_state.conn.cursor()
        p_payment_id = cur.var(int)
        p_balance = cur.var(float)
        p_status = cur.var(str)
        p_message = cur.var(str)
        try:
            cur.callproc("pkg_fine_service.pay_fine",
                         [int(fine_id), channel, amount,
                          p_payment_id, p_balance, p_status, p_message])
            if p_status.getvalue() == "OK":
                st.success(p_message.getvalue())
            else:
                st.error(p_message.getvalue())
        except oracledb.Error as e:
            st.error(ora_message(e))
        df = query("SELECT fine_id, status_code, total_due, amount_paid, balance "
                   "FROM vw_fine_details WHERE fine_id = :f", {"f": int(fine_id)})
        st.write("Fine after the call:")
        st.dataframe(df, hide_index=True)


# ------------------------------------------------------------
# Page 5: Audit log (admin only; Oracle blocks the clerk and the officer)
# ------------------------------------------------------------
elif page == "Audit log":
    st.title("Audit log")
    result = st.selectbox("Result", ["ALL", "DENIED", "ALLOWED"])
    try:
        df = query(
            "SELECT audit_id, TO_CHAR(changed_at,'YYYY-MM-DD HH24:MI:SS') AS changed_at, "
            "db_user, table_name, operation, result, record_id, message "
            "FROM audit_log WHERE (:r = 'ALL' OR result = :r) "
            "ORDER BY audit_id DESC FETCH FIRST 30 ROWS ONLY", {"r": result})
        st.dataframe(df, hide_index=True)
    except oracledb.Error as e:
        st.error("Oracle refused the query: " + ora_message(e))
        st.info("This is expected for the clerk: TRAFFIC_CLERK_ROLE has no "
                "SELECT on AUDIT_LOG (least privilege).")
