# Innovation - SalonEase web app (user interface + dashboard + security monitor)

**Options built:** User interface (Phase 0 plan) + Analytics dashboard + Security monitoring.
**Change from Phase 0:** the plan said Oracle APEX. I built the same ideas in **Python with Streamlit** because it connects directly to my local Oracle 21c PDB without installing APEX and ORDS, and it shows clearly that every action is a call to my own PL/SQL procedures. **[Rewrite this sentence in your own words.]**

| | |
|---|---|
| Tool | Python 3.10+, Streamlit (`streamlit>=1.30`), python-oracledb (`>=2.0`, thin mode: no Oracle client needed), pandas |
| Database | Oracle 21c, PDB `wed_27708_bernice_salonease_db` (my own PDB and data) |
| File | `app.py` (one commented file) |

## One app, three database users (Phase VI security)
| Login | Screen | What it uses in the database |
|---|---|---|
| `salon_receptionist` | Register client, Book appointment, Complete / cancel, Record payment, Recent bookings | procedures `pr_register_client`, `pr_search_clients`, `pr_book_appointment`, `pr_complete_appointment`, `pr_cancel_appointment`, `pr_record_payment`; functions `fn_calc_booking_total`, `fn_restricted_reason`; read-only `SELECT` on tables and `vw_booking_details` |
| `salon_manager` | Dashboard: KPIs, monthly revenue, most booked services, bookings by status with a stylist filter, daily revenue | `SELECT` on tables and views `vw_monthly_revenue`, `vw_service_popularity`, `vw_daily_revenue` |
| `salon_auditor` | Security monitor: denied vs allowed attempts per user per day, latest audit rows | `SELECT` on `audit_log` and `vw_audit_summary` |

The users, roles and grants are created by `security/08_security_roles_users.sql`.

## How to connect and run
1. Install once: `pip install -r innovation/requirements.txt`
2. Phase V, Phase VI and `security/07` + `08` scripts must be installed in the PDB.
3. From the repo folder: `streamlit run innovation/app.py` (a browser tab opens).
4. Sidebar: host `localhost`, port `1521`, service `wed_27708_bernice_salonease_db`, choose a user, type its password (`<your_password>`, the one set in `08_security_roles_users.sql`), press Connect.
5. Optional defaults can be set as environment variables (see `.env.example`). The password is never stored in a file.

## Security of the innovation (Task 4)
- **Least privilege:** the app never logs in as the owner `bernice_admin`. The receptionist has no INSERT/UPDATE/DELETE on any table, only EXECUTE on the approved procedures; only the auditor reads the audit log; the manager only reads.
- **Cannot bypass the rules:** the app contains no business rules. The weekday/holiday rule is a trigger, so a change from the app on a weekday is refused with ORA-20100, the app only displays the message, and the DENIED attempt appears in the audit log under `SALON_RECEPTIONIST`. The test-date tools of the rule package are executable by the owner only, so the app cannot move the clock.
- **No SQL injection:** queries use bind variables; procedures are called with `callproc` (parameters travel as data); the client search uses `pr_search_clients` (bind variables, whitelisted sort word, escaped wildcards).
- **No secrets in GitHub:** passwords are typed at run time; `.env` is in `.gitignore`.

## Code walk-through (for the defence)
- `connect()` opens the connection with the sidebar login and sets `CURRENT_SCHEMA` so table names resolve to the owner's; it gives no extra privilege.
- `query()` runs a SELECT with bind variables and returns a table for the charts.
- `act()` runs one action in one transaction: call the procedure, `commit()`; on an Oracle error nothing is committed and the clean message is shown.
- OUT and IN OUT parameters: `cur.var(oracledb.NUMBER)` makes a container; for IN OUT `setvalue(0, value)` puts the value in and `getvalue()` reads what the procedure sent back. The list of service ids is passed as an Oracle collection (`SYS.ODCINUMBERLIST`).
- `receptionist_screen()`, `manager_screen()`, `auditor_screen()`: the screen is chosen from the database user's name; the database grants decide what each can really do.

## Screenshots to take (save in `innovation/screenshots/`, PDB name visible in the sidebar)
1. Receptionist connected, banner and a client registered.
2. A booking created, and a double booking refused with the message.
3. A payment recorded.
4. A change refused on a weekday (red ORA-20100 message).
5. Manager dashboard, and auditor screen with the DENIED row.
