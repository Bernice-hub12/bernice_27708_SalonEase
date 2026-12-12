# SalonEase – Phase V: PL/SQL development

**Student:** IGIRANEZA Bernice Gentille | **ID:** 27708 | **Group:** C (Wednesday) | **Project:** SalonEase

All objects are created as `bernice_admin` in my PDB (`wed_27708_bernice_salonease_db`), on the tables built in Phase IV.

## 1. What I built

| Component | Objects | Parameters / notes |
|---|---|---|
| Procedures (5) | `pr_register_client`, `pr_book_appointment`, `pr_complete_appointment`, `pr_cancel_appointment`, `pr_record_payment` | IN, OUT and IN OUT all used (see below) |
| Functions (5) | `fn_time_to_min` (helper), `fn_is_valid_booking_time` (validate), `fn_is_stylist_available` (validate), `fn_calc_booking_total` (calculate), `fn_get_service_price` (look up) | Y/N text is returned instead of BOOLEAN so SQL and APEX can call them |
| Package (1) | `salonease_pkg` | Settings, error numbers, named exceptions, `fn_month_revenue`, `pr_close_past_bookings`, `pr_print_daily_revenue`; private `lf_month_start`, `lp_print_line` |
| Explicit cursors | `c_open_past` (bulk), `c_days` (report) | `BULK COLLECT ... LIMIT 100` and `FORALL` in `pr_close_past_bookings` |
| Window functions (5) | `analytics/13_window_functions.sql` | RANK, running SUM, LAG (twice), ROW_NUMBER |
| Exceptions | Every subprogram | Eight named exceptions and error numbers -20001 to -20008 |
| Transactions | `pr_book_appointment`, `pr_record_payment`, `pr_close_past_bookings` | SAVEPOINT + ROLLBACK TO; COMMIT left to the caller |

### Procedure parameters

| Procedure | IN | OUT | IN OUT | Task it performs |
|---|---|---|---|---|
| `pr_register_client` | first name, last name, phone, email (optional) | `p_client_id` | – | Registers a client once and reuses the record |
| `pr_book_appointment` | client, stylist, list of service ids, date, start time | `p_booking_id` | – | Books an appointment with its services as one unit |
| `pr_complete_appointment` | booking id | – | – | BOOKED → COMPLETED |
| `pr_cancel_appointment` | booking id | `p_previous_status` | – | BOOKED → CANCELLED, frees the slot |
| `pr_record_payment` | booking id, method | `p_payment_id` | `p_amount` | Records a (part) payment; NULL amount in = pays the balance, the amount recorded comes back out |

### Order to run the scripts

`01` package spec → `02–06` functions → `07–11` procedures → `12` package body → `tests/14_compile_check.sql` → `tests/15_phase5_tests.sql` → `analytics/13_window_functions.sql`.
The spec comes first because the functions and procedures use its constants and exceptions.

## 2. Design questions

**1. Which business problem does each subprogram solve, and why in the database?**
`pr_register_client` keeps one record per client and stops duplicate phones and emails. `pr_book_appointment` removes the double booking of the paper notebook. `pr_complete_appointment` and `pr_cancel_appointment` give every appointment a controlled life (BOOKED → COMPLETED or CANCELLED). `pr_record_payment` stops payment for a cancelled appointment or above the amount due. `fn_is_stylist_available` and `fn_is_valid_booking_time` are the double-booking and opening-hours rules. `fn_calc_booking_total` and `fn_get_service_price` give one source for prices and totals. `pr_close_past_bookings` turns forgotten appointments into NO_SHOW so the no-show statistics are true.
These rules live in the database because several programs will use them (the APEX app, the dashboard, scripts, a future mobile app). If each program had its own copy, one copy would eventually differ and a double booking could get through. In the database the rule is written once and no program can skip it.

**2. How will the code keep working if a column's type or size changes?**
Every parameter and variable that holds table data is declared with `%TYPE` (for example `client.phone%TYPE`, `booking.start_time%TYPE`), and the status constants in the package use `booking.status%TYPE`. If a column grows from VARCHAR2(15) to VARCHAR2(20), the code follows without edits (Oracle recompiles the dependent objects). No `SELECT *` and no positional `INSERT` without a column list are used.

**3. Which values might change, and how are they kept out of the code?**
Opening and closing time, the list of payment methods, the status words and the error numbers are constants in `salonease_pkg` (`gc_open_minute`, `gc_close_minute`, `gc_payment_methods`, `gc_status_*`, `gc_err_*`). To open at 07:00, one number changes in the spec. Prices and durations are not in the code at all: they are read from the `service` table. The batch size of the cursor (100) is a local constant.

**4. Which Oracle errors can each subprogram raise, and what does the user see?**

| Oracle error | Where | What the user sees |
|---|---|---|
| ORA-00001 (duplicate key) | `pr_register_client`, `pr_book_appointment` | -20005 "A client with the phone number … is already registered." / "The same service is listed twice in one booking." |
| ORA-02290 (CHECK failed) | `pr_register_client` | -20008 "The phone number must have 9 to 14 digits …" |
| ORA-01403 NO_DATA_FOUND | `pr_complete/cancel/record`, `fn_get_service_price` | -20003 "Booking 99 does not exist." |
| ORA-02291 (parent missing) | `pr_book_appointment` | Prevented: client, stylist and services are checked first (-20003) |
| Business rule broken | all | -20001 stylist booked, -20002 bad or past time, -20004 wrong status, -20006 bad payment, -20007 inactive stylist, -20008 bad input |

Every subprogram either handles the Oracle error and re-raises it as a clear `RAISE_APPLICATION_ERROR` message, or (for the multi-step ones) rolls back to its savepoint and re-raises the original message. The named exceptions in the package (`ex_stylist_unavailable` …) let the APEX page catch each case.

**5. Where does each COMMIT happen?**
In the program that calls the procedure, never inside it. The procedure is one step of a larger unit of work (for example, "book the appointment and send the confirmation", or a test that must be undone), so only the caller knows when the whole job is complete. Each procedure protects itself with a SAVEPOINT and rolls back only its own changes, then the caller commits (the APEX page process commits after a successful call; the test script ends with ROLLBACK).

**6. What does each window-function result tell the business?**

| # | Function | Result | Decision |
|---|---|---|---|
| Q1 | `RANK() OVER (PARTITION BY month ORDER BY revenue DESC)` | Stylist ranking per month | Reward the top stylist; coach the one who ranks last every month |
| Q2 | `SUM() OVER (PARTITION BY month ORDER BY day)` | Month-to-date revenue | Check against the monthly target; plan promotions for slow weeks |
| Q3 | `LAG()` on monthly revenue | Change against the previous month, in amount and % | Act when revenue falls month after month |
| Q4 | `ROW_NUMBER() OVER (PARTITION BY category ORDER BY times_booked DESC)` | Two most booked services per category | Promote and bundle the top services; review those that never rank |
| Q5 | `LAG(booking_date)` per client | Days between a client's visits | Send a reminder to clients away far longer than the average gap |

**7. How do I prove every object compiled?**
`tests/14_compile_check.sql` lists all objects with their status (all VALID), counts the invalid ones (0) and queries `USER_ERRORS` (no rows). Screenshots are in `screenshots/`.

**8. Naming convention and why it matters.**
`fn_` functions, `pr_` procedures, `_pkg` packages, `c_` cursors, `ex_` exceptions (`e_` when local), `p_` parameters, `v_` local variables, `gc_` package constants, `c_` local constants, `t_` types, `lp_`/`lf_` private package subprograms, `sp_` savepoints. Script names are numbered in run order. A convention lets anyone tell at a glance what a name is and where it comes from (a parameter and a column can never be confused), so reading, reviewing and fixing the code is faster and mistakes are fewer.

## 3. Testing questions

All tests are in `tests/15_phase5_tests.sql`. The output is recorded in `tests/phase5_test_results.txt`; each line has PASS/FAIL, the test number, what is tested, the **expected** and the **actual** result, so a reader compares them directly. The script ends with `ROLLBACK`, so the database is unchanged.

1. **Normal inputs that must succeed:** F-01, F-10, F-20, F-30, R-01, B-01, B-12, D-01, D-10, P-01, K-01, K-10. They pass.
2. **Edge cases on the rule boundaries:** booking exactly at opening (08:00) and exactly ending at closing (19:30 + 30 min); a booking that starts the minute another ends (10:30 after 10:00–10:30; 15:15 after 14:00 + 75 min); an appointment dated today (complete: allowed; closing job: not closed); a payment of exactly the balance; the shortest phone (9 digits); a month with no payments.
3. **Invalid inputs that must be rejected:** overlapping time (-20001); 07:45, 19:45, yesterday, "9:30" (-20002); unknown client, stylist, service or booking (-20003); completing a future or finished booking, cancelling a cancelled or past one, paying a BOOKED or CANCELLED one (-20004); duplicate phone, email or service (-20005); payment of 0, a negative amount, above the balance or twice (-20006); inactive stylist (-20007); empty service list, bad phone, bad email, blank name, unknown method, month 13 (-20008).
4. **How each test is recorded:** one line per test with expected and actual values, spooled to a text file, plus screenshots with the PDB name.
5. **Proof that a failed transaction leaves the data unchanged:** B-40 books services 1 and 9999. The booking row and the first service line are written, then service 9999 fails. B-41 to B-43 show the booking count is unchanged, no service line is orphaned and the stylist has nothing on that day. The Z tests at the end show every table has the same row count as before the tests started.
