# ============================================================
# Script   : app.py
# Student  : IGIRANEZA Bernice Gentille   ID: 27708
# Group    : C (Wednesday)
# Project  : SalonEase: Salon Appointment and Management System
# Phase    : VII - Innovation (user interface + dashboard + security monitor)
# ============================================================
# A Streamlit web app connected to the LIVE Oracle PDB. One app, three database users, three different screens:
#   salon_receptionist : register clients, book, complete/cancel, record payments (only by calling the Phase V procedures)
#   salon_manager      : dashboard (revenue, bookings, no-show rate, popular services) read from the views
#   salon_auditor      : security monitor (audit log, denied attempts)
# The app contains NO business rules. Slot checks, payment limits, status rules and the weekday/holiday rule are in PL/SQL
# (procedures and triggers). If the receptionist changes data on a weekday, the Phase VI trigger refuses with ORA-20100
# and the app only shows Oracle's message. The app logs in as these low-privilege users, never as the owner bernice_admin.
import datetime as dt
import os
import re

import oracledb
import pandas as pd
import streamlit as st

st.set_page_config(page_title="SalonEase", layout="wide")

# ---------- settings (no secrets here: the password is typed in the sidebar and kept only in memory) ----------
DEFAULT_HOST = os.getenv("SALON_HOST", "localhost")
DEFAULT_PORT = os.getenv("SALON_PORT", "1521")
DEFAULT_SERVICE = os.getenv("SALON_SERVICE", "wed_27708_bernice_salonease_db")
SCHEMA = os.getenv("SALON_SCHEMA", "BERNICE_ADMIN")      # the schema that owns the tables and procedures
if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_$#]{0,29}", SCHEMA):
    st.error("SALON_SCHEMA is not a valid Oracle name.")
    st.stop()


# ---------- connection helpers ----------
def connect():
    """Open a connection with the sidebar credentials, then point the session at the schema that owns the objects.
    CURRENT_SCHEMA only changes how names are looked up; the user keeps ONLY his own privileges."""
    c = st.session_state["creds"]
    conn = oracledb.connect(user=c["user"], password=c["password"], dsn=f"{c['host']}:{c['port']}/{c['service']}")
    conn.cursor().execute(f"ALTER SESSION SET CURRENT_SCHEMA = {SCHEMA}")     # SCHEMA was validated above
    return conn


def clean_error(e):
    """Oracle's message without the technical ORA-06512 stack lines."""
    text = e.args[0].message if e.args and hasattr(e.args[0], "message") else str(e)
    return "\n".join(l for l in text.splitlines() if not l.startswith("ORA-06512")).strip()


def query(sql, params=None):
    """Run a SELECT with bind variables (never string-built SQL) and return a DataFrame."""
    with connect() as conn:
        cur = conn.cursor()
        cur.execute(sql, params or {})
        cols = [c[0].lower() for c in cur.description]
        return pd.DataFrame(cur.fetchall(), columns=cols)


def act(work):
    """Run one business action = call PL/SQL inside one transaction. Commit if it worked, show Oracle's message if it did not."""
    try:
        with connect() as conn:
            cur = conn.cursor()
            result = work(cur)
            conn.commit()
            return result
    except oracledb.DatabaseError as e:
        st.error(clean_error(e))
    except Exception as e:                       # for example: the database cannot be reached
        st.error(f"Could not complete the action: {e}")
    return None


# ---------- login (sidebar) ----------
with st.sidebar:
    st.header("Connect to the database")
    host = st.text_input("Host", DEFAULT_HOST)
    port = st.text_input("Port", DEFAULT_PORT)
    service = st.text_input("Service name (PDB)", DEFAULT_SERVICE)
    user = st.selectbox("Database user", ["salon_receptionist", "salon_manager", "salon_auditor"])
    password = st.text_input("Password", type="password")
    if st.button("Connect"):
        st.session_state["creds"] = dict(host=host, port=port, service=service, user=user, password=password)
        try:
            with connect() as conn:
                st.session_state["who"] = conn.cursor().execute(
                    "SELECT SYS_CONTEXT('USERENV','SESSION_USER'), SYS_CONTEXT('USERENV','CON_NAME') FROM dual").fetchone()
        except oracledb.DatabaseError as e:
            st.session_state.pop("creds", None)
            st.session_state.pop("who", None)
            st.error(clean_error(e))
    if "who" in st.session_state:
        st.success(f"Connected as {st.session_state['who'][0]} to {st.session_state['who'][1]}")

st.title("SalonEase")
if "creds" not in st.session_state or "who" not in st.session_state:
    st.info("Choose a database user in the sidebar, type its password and press Connect.")
    st.stop()

ROLE = st.session_state["who"][0]


# =====================================================================================================
# RECEPTIONIST: tables are read-only for this user; every change is a procedure call
# =====================================================================================================
def receptionist_screen():
    reason = query("SELECT fn_restricted_reason(NULL) AS reason FROM dual").iloc[0]["reason"]
    if reason is None:
        st.success("Changes are allowed today (weekend, not a public holiday).")
    else:
        st.warning(f"The database rule blocks changes today: {reason}. You can still look at the data.")

    tabs = st.tabs(["Register client", "Book appointment", "Complete / cancel", "Record payment", "Recent bookings"])

    with tabs[0]:
        st.subheader("Register a new client")
        with st.form("register"):
            fn = st.text_input("First name")
            ln = st.text_input("Last name")
            ph = st.text_input("Phone (example +250788123456)")
            em = st.text_input("Email (optional)")
            if st.form_submit_button("Register"):
                def work(cur):
                    new_id = cur.var(oracledb.NUMBER)                         # OUT parameter
                    cur.callproc("pr_register_client", [fn, ln, ph, em or None, new_id])
                    return int(new_id.getvalue())
                cid = act(work)
                if cid:
                    st.success(f"Client registered with id {cid}.")

    with tabs[1]:
        st.subheader("Book an appointment")
        term = st.text_input("Find the client (name or phone, at least 2 characters)")
        found = []
        if term:
            def search(cur):
                out = cur.var(oracledb.CURSOR)                                # REF CURSOR from the injection-safe procedure
                cur.callproc("pr_search_clients", [term, "NAME", out])
                return out.getvalue().fetchmany(50)
            found = act(search) or []
        labels = {f"{r[2]} {r[1]} ({r[3]})": r[0] for r in found}
        who = st.selectbox("Client", list(labels) or ["(search first)"])
        stylists = query("SELECT stylist_id, stylist_code FROM stylist WHERE status = 'ACTIVE' ORDER BY stylist_code")
        services = query("SELECT service_id, service_name, price, duration_min FROM service ORDER BY service_id")
        s_code = st.selectbox("Stylist", list(stylists["stylist_code"]))
        names = {f"{r.service_name} ({r.price}, {r.duration_min} min)": int(r.service_id) for r in services.itertuples()}
        picked = st.multiselect("Services (one or more)", list(names))
        day = st.date_input("Date", dt.date.today() + dt.timedelta(days=1))
        times = [f"{h:02d}:{m:02d}" for h in range(8, 20) for m in (0, 15, 30, 45)]
        start = st.selectbox("Start time", times, index=times.index("10:00"))
        if st.button("Book"):
            if who not in labels or not picked:
                st.error("Search and choose a client, and choose at least one service.")
            else:
                def work(cur):
                    new_id = cur.var(oracledb.NUMBER)
                    sid = int(stylists.loc[stylists["stylist_code"] == s_code, "stylist_id"].iloc[0])
                    list_type = cur.connection.gettype("SYS.ODCINUMBERLIST")      # the procedure takes a list of service ids
                    ids = list_type.newobject([names[p] for p in picked])
                    cur.callproc("pr_book_appointment", [labels[who], sid, ids, dt.datetime.combine(day, dt.time.min), start, new_id])
                    bid = int(new_id.getvalue())
                    total = cur.callfunc("fn_calc_booking_total", oracledb.NUMBER, [bid])
                    return bid, total
                res = act(work)
                if res:
                    st.success(f"Booking {res[0]} created. Total price: {res[1]}.")

    with tabs[2]:
        st.subheader("Complete or cancel a booking")
        bid = st.number_input("Booking id", min_value=1, step=1, key="st_bid")
        c1, c2 = st.columns(2)
        if c1.button("Mark COMPLETED"):
            if act(lambda cur: cur.callproc("pr_complete_appointment", [int(bid)]) or True):
                st.success(f"Booking {int(bid)} is now COMPLETED.")
        if c2.button("Cancel booking"):
            def work(cur):
                prev = cur.var(oracledb.STRING)
                cur.callproc("pr_cancel_appointment", [int(bid), prev])
                return prev.getvalue()
            res = act(work)
            if res:
                st.success(f"Booking {int(bid)} cancelled (it was {res}).")

    with tabs[3]:
        st.subheader("Record a payment")
        bid = st.number_input("Booking id", min_value=1, step=1, key="pay_bid")
        method = st.selectbox("Method", ["CASH", "MOBILE_MONEY", "CARD"])
        amount = st.number_input("Amount handed over (0 = pay the whole balance)", min_value=0.0, step=1.0)
        if st.button("Record payment"):
            def work(cur):
                amt = cur.var(oracledb.NUMBER)
                amt.setvalue(0, amount if amount > 0 else None)               # IN OUT: value goes in (NULL = whole balance) ...
                pid = cur.var(oracledb.NUMBER)
                cur.callproc("pr_record_payment", [int(bid), method, amt, pid])
                return amt.getvalue(), int(pid.getvalue())                    # ... and the amount really recorded comes out
            res = act(work)
            if res:
                st.success(f"Payment {res[1]} recorded: {res[0]}.")

    with tabs[4]:
        st.subheader("Latest 30 bookings")
        st.dataframe(query("SELECT * FROM vw_booking_details ORDER BY booking_id DESC FETCH FIRST 30 ROWS ONLY"))


# =====================================================================================================
# MANAGER: reads reports (views), changes nothing
# =====================================================================================================
def manager_screen():
    k = query("""SELECT (SELECT COUNT(*) FROM client) AS clients,
                        (SELECT COUNT(*) FROM booking) AS bookings,
                        (SELECT NVL(SUM(amount), 0) FROM payment) AS revenue,
                        (SELECT ROUND(100 * COUNT(CASE WHEN status = 'NO_SHOW' THEN 1 END) / COUNT(*), 1) FROM booking) AS noshow_pct
                 FROM dual""").iloc[0]
    c1, c2, c3, c4 = st.columns(4)
    c1.metric("Clients", int(k["clients"]))
    c2.metric("Bookings", int(k["bookings"]))
    c3.metric("Revenue", f"{k['revenue']:,.0f}")
    c4.metric("No-show rate", f"{k['noshow_pct']} %")

    left, right = st.columns(2)
    with left:
        st.subheader("Monthly revenue")
        m = query("SELECT pay_month, revenue FROM vw_monthly_revenue ORDER BY pay_month")
        st.line_chart(m.set_index("pay_month")["revenue"])
    with right:
        st.subheader("Most booked services")
        s = query("SELECT service_name, times_booked FROM vw_service_popularity ORDER BY times_booked DESC")
        st.bar_chart(s.set_index("service_name")["times_booked"])

    st.subheader("Bookings by status (filter by stylist)")
    stylists = query("SELECT stylist_code FROM stylist ORDER BY stylist_code")
    choice = st.selectbox("Stylist", ["All"] + list(stylists["stylist_code"]))
    if choice == "All":
        df = query("SELECT status, COUNT(*) AS bookings FROM booking GROUP BY status ORDER BY status")
    else:
        df = query("""SELECT b.status, COUNT(*) AS bookings FROM booking b JOIN stylist s ON s.stylist_id = b.stylist_id
                      WHERE s.stylist_code = :code GROUP BY b.status ORDER BY b.status""", {"code": choice})
    st.bar_chart(df.set_index("status")["bookings"])

    st.subheader("Daily revenue (last 14 days with payments)")
    d = query("SELECT pay_date, revenue FROM (SELECT * FROM vw_daily_revenue ORDER BY pay_date DESC FETCH FIRST 14 ROWS ONLY) ORDER BY pay_date")
    st.bar_chart(d.set_index("pay_date")["revenue"])


# =====================================================================================================
# AUDITOR: reads the audit log only
# =====================================================================================================
def auditor_screen():
    st.subheader("Denied and allowed attempts to change data")
    summary = query("SELECT audit_day, db_user, result, SUM(attempts) AS attempts FROM vw_audit_summary GROUP BY audit_day, db_user, result ORDER BY audit_day")
    if summary.empty:
        st.write("The audit log is empty.")
    else:
        denied = summary[summary["result"] == "DENIED"]
        st.caption("Denied attempts per user per day")
        if denied.empty:
            st.write("No denied attempts recorded yet.")
        else:
            st.bar_chart(denied.pivot_table(index="audit_day", columns="db_user", values="attempts", aggfunc="sum").fillna(0))
        st.caption("Allowed versus denied per day")
        st.bar_chart(summary.pivot_table(index="audit_day", columns="result", values="attempts", aggfunc="sum").fillna(0))
    st.caption("Latest 50 audit rows")
    st.dataframe(query("""SELECT audit_id, db_user, audit_time, table_name, operation, result, rows_affected, reason
                          FROM audit_log ORDER BY audit_id DESC FETCH FIRST 50 ROWS ONLY"""))


try:
    if ROLE == "SALON_RECEPTIONIST":
        receptionist_screen()
    elif ROLE == "SALON_MANAGER":
        manager_screen()
    elif ROLE == "SALON_AUDITOR":
        auditor_screen()
    else:
        st.warning(f"This app is built for salon_receptionist, salon_manager and salon_auditor. You are {ROLE}.")
except oracledb.DatabaseError as e:
    st.error(clean_error(e))
