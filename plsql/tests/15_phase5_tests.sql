-- ============================================================
-- Script   : 15_phase5_tests.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Phase V tests: every function, procedure and the package.
-- Each line shows PASS or FAIL, the test number, what is tested, the EXPECTED result and the ACTUAL result.
-- The script ends with ROLLBACK, so the database is left exactly as it was found (the last test proves it).
-- Test numbers: F = functions, R = register, B = book, D = complete/cancel, P = payment, K = package, Z = rollback proof.
-- Ids used: client 1, stylist 1 = S1 ... stylist 6 = S6, service 1 = Basic Style (30 min, 50), service 2 = Standard Style (45 min, 60).
-- Rows created for the tests are dated tomorrow (future) or yesterday (past), so the tests work on any day.


SET SERVEROUTPUT ON SIZE UNLIMITED
SET ECHO OFF
SET FEEDBACK OFF
SET LINESIZE 250
SPOOL phase5_test_results.txt

DECLARE
  v_pass       PLS_INTEGER := 0;
  v_fail       PLS_INTEGER := 0;
  v_tomorrow   CONSTANT DATE := TRUNC(SYSDATE) + 1;

  v_txt        VARCHAR2(200);
  v_num        NUMBER;
  v_sid        NUMBER;
  v_bdate      DATE;
  v_btime      VARCHAR2(5);

  v_new_client NUMBER;
  v_client2    NUMBER;
  v_client3    NUMBER;
  v_b1 NUMBER;  v_b2 NUMBER;  v_b3 NUMBER;  v_b4 NUMBER;  v_b5 NUMBER;  v_b6 NUMBER;  v_b7 NUMBER;
  v_p1 NUMBER;  v_p2 NUMBER;  v_p3 NUMBER;  v_today NUMBER;
  v_c1 NUMBER;  v_c2 NUMBER;  v_c3 NUMBER;
  v_amt        NUMBER;
  v_pay        NUMBER;
  v_prev       VARCHAR2(10);
  v_closed     PLS_INTEGER;
  v_exp        PLS_INTEGER;

  v_booking_0  PLS_INTEGER;
  v_bs_0       PLS_INTEGER;
  v_payment_0  PLS_INTEGER;
  v_client_0   PLS_INTEGER;
  v_before     PLS_INTEGER;
  v_after      PLS_INTEGER;

  ---------------------------------------------------------------- test helpers
  PROCEDURE log_result (p_id IN VARCHAR2, p_desc IN VARCHAR2, p_expected IN VARCHAR2, p_actual IN VARCHAR2)
  IS
    v_ok BOOLEAN := (p_expected = p_actual) OR (p_expected IS NULL AND p_actual IS NULL);
  BEGIN
    IF v_ok THEN v_pass := v_pass + 1; ELSE v_fail := v_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(RPAD(CASE WHEN v_ok THEN 'PASS' ELSE 'FAIL' END, 6) || RPAD(p_id, 7) || RPAD(p_desc, 70)
                         || 'expected=' || RPAD(NVL(p_expected, 'NULL'), 11) || ' actual=' || NVL(p_actual, 'NULL'));
  END log_result;

  -- Runs a PL/SQL block that must FAIL with the given error number.
  PROCEDURE expect_error (p_id IN VARCHAR2, p_desc IN VARCHAR2, p_code IN NUMBER, p_block IN VARCHAR2)
  IS
  BEGIN
    EXECUTE IMMEDIATE p_block;
    log_result(p_id, p_desc, 'ORA' || p_code, 'no error');
  EXCEPTION
    WHEN OTHERS THEN
      log_result(p_id, p_desc, 'ORA' || p_code, 'ORA' || SQLCODE);
  END expect_error;

  -- Runs a PL/SQL block that must SUCCEED.
  PROCEDURE expect_ok (p_id IN VARCHAR2, p_desc IN VARCHAR2, p_block IN VARCHAR2)
  IS
  BEGIN
    EXECUTE IMMEDIATE p_block;
    log_result(p_id, p_desc, 'OK', 'OK');
  EXCEPTION
    WHEN OTHERS THEN
      log_result(p_id, p_desc, 'OK', 'ORA' || SQLCODE);
  END expect_ok;

  -- Builds the block that calls pr_book_appointment (p_day is days from today, p_services like '1,2').
  FUNCTION book_block (p_client IN VARCHAR2, p_stylist IN VARCHAR2, p_services IN VARCHAR2,
                       p_day IN VARCHAR2, p_time IN VARCHAR2) RETURN VARCHAR2
  IS
  BEGIN
    RETURN q'[DECLARE b NUMBER; BEGIN pr_book_appointment(]' || p_client || ',' || p_stylist
        || ',sys.odcinumberlist(' || p_services || q'[),TRUNC(SYSDATE)+]' || p_day
        || q'[,']' || p_time || q'[',b); END;]';
  END book_block;

  -- Builds the block that calls pr_record_payment (p_amount NULL pays the whole balance).
  FUNCTION pay_block (p_booking IN VARCHAR2, p_method IN VARCHAR2, p_amount IN VARCHAR2) RETURN VARCHAR2
  IS
  BEGIN
    RETURN q'[DECLARE a NUMBER := ]' || NVL(p_amount, 'NULL') || q'[; p NUMBER; BEGIN pr_record_payment(]'
        || p_booking || q'[,']' || p_method || q'[',a,p); END;]';
  END pay_block;

  -- Test setup: a one-service booking (service 1, price 50) inserted directly, so past dates and any status are possible.
  FUNCTION add_booking (p_stylist IN NUMBER, p_day IN NUMBER, p_time IN VARCHAR2, p_status IN VARCHAR2) RETURN NUMBER
  IS
    v_id NUMBER;
  BEGIN
    INSERT INTO booking (client_id, stylist_id, booking_date, start_time, status)
    VALUES (1, p_stylist, TRUNC(SYSDATE) + p_day, p_time, p_status)
    RETURNING booking_id INTO v_id;
    INSERT INTO booking_service (booking_id, service_id, unit_price) VALUES (v_id, 1, 50);
    RETURN v_id;
  END add_booking;

BEGIN
  DBMS_OUTPUT.PUT_LINE('SalonEase Phase V tests | ' || TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS')
                       || ' | PDB ' || SYS_CONTEXT('USERENV', 'CON_NAME') || ' | user ' || USER);
  DBMS_OUTPUT.PUT_LINE(RPAD('-', 140, '-'));

  -- Snapshot, to prove at the end that the tests changed nothing.
  SELECT COUNT(*) INTO v_booking_0 FROM booking;
  SELECT COUNT(*) INTO v_bs_0      FROM booking_service;
  SELECT COUNT(*) INTO v_payment_0 FROM payment;
  SELECT COUNT(*) INTO v_client_0  FROM client;

  SELECT stylist_code INTO v_txt FROM stylist WHERE stylist_id = 1;
  log_result('S-00', 'setup check: stylist 1 is S1', 'S1', v_txt);

  ------------------------------------------------------------------ FUNCTIONS
  log_result('F-01', 'fn_time_to_min: 08:00 is 480 minutes', '480', TO_CHAR(fn_time_to_min('08:00')));
  log_result('F-02', 'fn_time_to_min edge: 23:59 is 1439 (last minute of the day)', '1439', TO_CHAR(fn_time_to_min('23:59')));
  expect_error('F-03', 'fn_time_to_min invalid: 24:00 (hour above 23)', -20002, q'[DECLARE n NUMBER; BEGIN n := fn_time_to_min('24:00'); END;]');
  expect_error('F-04', 'fn_time_to_min invalid: 08:60 (minutes above 59)', -20002, q'[DECLARE n NUMBER; BEGIN n := fn_time_to_min('08:60'); END;]');
  expect_error('F-05', 'fn_time_to_min invalid: 9:30 (needs two digits)', -20002, q'[DECLARE n NUMBER; BEGIN n := fn_time_to_min('9:30'); END;]');
  expect_error('F-06', 'fn_time_to_min invalid: NULL', -20002, q'[DECLARE n NUMBER; BEGIN n := fn_time_to_min(NULL); END;]');

  log_result('F-10', 'fn_is_valid_booking_time edge: tomorrow 08:00, 30 min (opening time)', 'Y', fn_is_valid_booking_time(v_tomorrow, '08:00', 30));
  log_result('F-11', 'fn_is_valid_booking_time invalid: 07:45 (before opening)', 'N', fn_is_valid_booking_time(v_tomorrow, '07:45', 30));
  log_result('F-12', 'fn_is_valid_booking_time edge: 19:30, 30 min ends exactly at closing', 'Y', fn_is_valid_booking_time(v_tomorrow, '19:30', 30));
  log_result('F-13', 'fn_is_valid_booking_time invalid: 19:45, 30 min ends after closing', 'N', fn_is_valid_booking_time(v_tomorrow, '19:45', 30));
  log_result('F-14', 'fn_is_valid_booking_time invalid: 19:30, 31 min ends 1 minute late', 'N', fn_is_valid_booking_time(v_tomorrow, '19:30', 31));
  log_result('F-15', 'fn_is_valid_booking_time invalid: yesterday', 'N', fn_is_valid_booking_time(TRUNC(SYSDATE) - 1, '10:00', 30));
  log_result('F-16', 'fn_is_valid_booking_time invalid: unreadable time xx', 'N', fn_is_valid_booking_time(v_tomorrow, 'xx', 30));

  log_result('F-20', 'fn_get_service_price: service 1 costs 50', '50', TO_CHAR(fn_get_service_price(1)));
  log_result('F-21', 'fn_get_service_price: service 8 costs 42', '42', TO_CHAR(fn_get_service_price(8)));
  expect_error('F-22', 'fn_get_service_price invalid: service 9999 does not exist', -20003, q'[DECLARE n NUMBER; BEGIN n := fn_get_service_price(9999); END;]');

  SELECT NVL(SUM(unit_price), 0) INTO v_num FROM booking_service WHERE booking_id = 0;
  log_result('F-30', 'fn_calc_booking_total: booking 0 equals SUM(unit_price) of its lines', TO_CHAR(v_num), TO_CHAR(fn_calc_booking_total(0)));
  expect_error('F-31', 'fn_calc_booking_total invalid: booking 999999 does not exist', -20003, q'[DECLARE n NUMBER; BEGIN n := fn_calc_booking_total(999999); END;]');

  SELECT stylist_id, booking_date, start_time INTO v_sid, v_bdate, v_btime FROM booking WHERE booking_id = 0;
  log_result('F-40', 'fn_is_stylist_available: the slot of existing booking 0 is taken', 'N', fn_is_stylist_available(v_sid, v_bdate, v_btime, 30));
  log_result('F-41', 'fn_is_stylist_available: S1 tomorrow 10:00 is free (nothing booked yet)', 'Y', fn_is_stylist_available(1, v_tomorrow, '10:00', 30));
  expect_error('F-42', 'fn_is_stylist_available invalid: no stylist given', -20008, q'[DECLARE s VARCHAR2(1); BEGIN s := fn_is_stylist_available(NULL, SYSDATE, '10:00', 30); END;]');

  ------------------------------------------------------------------ pr_register_client
  pr_register_client('Test', 'Client', '+250788000001', 'Test.Client@Example.com', v_new_client);
  log_result('R-01', 'pr_register_client: normal client gets an id', 'NOTNULL', CASE WHEN v_new_client IS NOT NULL THEN 'NOTNULL' ELSE 'NULL' END);
  SELECT email INTO v_txt FROM client WHERE client_id = v_new_client;
  log_result('R-02', 'pr_register_client: email is stored in lower case', 'test.client@example.com', v_txt);

  pr_register_client('Space', 'Phone', '+250 788 000 002', NULL, v_client2);
  SELECT phone INTO v_txt FROM client WHERE client_id = v_client2;
  log_result('R-03', 'pr_register_client edge: spaces inside the phone are removed', '+250788000002', v_txt);

  pr_register_client('Nine', 'Digits', '788000003', NULL, v_client3);
  log_result('R-04', 'pr_register_client edge: 9-digit phone (shortest allowed)', 'NOTNULL', CASE WHEN v_client3 IS NOT NULL THEN 'NOTNULL' ELSE 'NULL' END);

  expect_error('R-10', 'pr_register_client invalid: phone already registered', -20005,
    q'[DECLARE c NUMBER; BEGIN pr_register_client('Dup','Phone','+250788000001','other@example.com',c); END;]');
  expect_error('R-11', 'pr_register_client invalid: email already registered', -20005,
    q'[DECLARE c NUMBER; BEGIN pr_register_client('Dup','Email','+250788000009','test.client@example.com',c); END;]');
  expect_error('R-12', 'pr_register_client invalid: 8-digit phone (one digit too short)', -20008,
    q'[DECLARE c NUMBER; BEGIN pr_register_client('Short','Phone','78800004',NULL,c); END;]');
  expect_error('R-13', 'pr_register_client invalid: email without @', -20008,
    q'[DECLARE c NUMBER; BEGIN pr_register_client('Bad','Email','+250788000005','abc',c); END;]');
  expect_error('R-14', 'pr_register_client invalid: blank first name', -20008,
    q'[DECLARE c NUMBER; BEGIN pr_register_client('   ','Name','+250788000006',NULL,c); END;]');
  expect_error('R-15', 'pr_register_client invalid: phone missing', -20008,
    q'[DECLARE c NUMBER; BEGIN pr_register_client('No','Phone',NULL,NULL,c); END;]');

  ------------------------------------------------------------------ pr_book_appointment
  pr_book_appointment(v_new_client, 1, sys.odcinumberlist(1), v_tomorrow, '10:00', v_b1);
  log_result('B-01', 'pr_book_appointment: normal booking gets an id', 'NOTNULL', CASE WHEN v_b1 IS NOT NULL THEN 'NOTNULL' ELSE 'NULL' END);
  SELECT status INTO v_txt FROM booking WHERE booking_id = v_b1;
  log_result('B-02', 'pr_book_appointment: new booking status is BOOKED', 'BOOKED', v_txt);
  log_result('B-03', 'pr_book_appointment: total of the new booking is 50', '50', TO_CHAR(fn_calc_booking_total(v_b1)));

  expect_error('B-10', 'pr_book_appointment invalid: S1 again at 10:15 overlaps the 10:00-10:30 booking', -20001, book_block(v_new_client, '1', '1', '1', '10:15'));
  pr_book_appointment(v_new_client, 1, sys.odcinumberlist(1), v_tomorrow, '10:30', v_b2);
  log_result('B-11', 'pr_book_appointment edge: 10:30 starts exactly when 10:00-10:30 ends', 'NOTNULL', CASE WHEN v_b2 IS NOT NULL THEN 'NOTNULL' ELSE 'NULL' END);
  pr_book_appointment(v_new_client, 2, sys.odcinumberlist(1), v_tomorrow, '10:00', v_b3);
  log_result('B-12', 'pr_book_appointment: a different stylist at the same time is fine', 'NOTNULL', CASE WHEN v_b3 IS NOT NULL THEN 'NOTNULL' ELSE 'NULL' END);

  pr_book_appointment(v_new_client, 1, sys.odcinumberlist(1), v_tomorrow, '08:00', v_b4);
  log_result('B-13', 'pr_book_appointment edge: 08:00 (opening time)', 'NOTNULL', CASE WHEN v_b4 IS NOT NULL THEN 'NOTNULL' ELSE 'NULL' END);
  pr_book_appointment(v_new_client, 1, sys.odcinumberlist(1), v_tomorrow, '19:30', v_b5);
  log_result('B-14', 'pr_book_appointment edge: 19:30, 30 min, ends at closing', 'NOTNULL', CASE WHEN v_b5 IS NOT NULL THEN 'NOTNULL' ELSE 'NULL' END);
  expect_error('B-15', 'pr_book_appointment invalid: 07:45 is before opening', -20002, book_block(v_new_client, '3', '1', '1', '07:45'));
  expect_error('B-16', 'pr_book_appointment invalid: 19:45 ends after closing', -20002, book_block(v_new_client, '3', '1', '1', '19:45'));
  expect_error('B-17', 'pr_book_appointment invalid: yesterday', -20002, book_block(v_new_client, '3', '1', '(-1)', '10:00'));
  expect_error('B-18', 'pr_book_appointment invalid: time 9:30 is not HH:MI', -20002, book_block(v_new_client, '3', '1', '1', '9:30'));

  expect_error('B-20', 'pr_book_appointment invalid: client 999999 does not exist', -20003, book_block('999999', '3', '1', '1', '12:00'));
  expect_error('B-21', 'pr_book_appointment invalid: stylist 999 does not exist', -20003, book_block(TO_CHAR(v_new_client), '999', '1', '1', '12:00'));
  UPDATE stylist SET status = 'INACTIVE' WHERE stylist_id = 6;
  expect_error('B-22', 'pr_book_appointment invalid: stylist S6 is INACTIVE', -20007, book_block(TO_CHAR(v_new_client), '6', '1', '1', '12:00'));
  UPDATE stylist SET status = 'ACTIVE' WHERE stylist_id = 6;
  expect_error('B-23', 'pr_book_appointment invalid: empty service list', -20008, book_block(TO_CHAR(v_new_client), '3', '', '1', '12:00'));
  expect_error('B-24', 'pr_book_appointment invalid: same service listed twice', -20005, book_block(TO_CHAR(v_new_client), '3', '1,1', '1', '12:00'));

  pr_book_appointment(v_new_client, 3, sys.odcinumberlist(1, 2), v_tomorrow, '14:00', v_b6);
  log_result('B-30', 'pr_book_appointment: two services, total is 50 + 60 = 110', '110', TO_CHAR(fn_calc_booking_total(v_b6)));
  expect_error('B-31', 'pr_book_appointment invalid: 15:00 overlaps 14:00 + 75 minutes (ends 15:15)', -20001, book_block(TO_CHAR(v_new_client), '3', '1', '1', '15:00'));
  pr_book_appointment(v_new_client, 3, sys.odcinumberlist(1), v_tomorrow, '15:15', v_b7);
  log_result('B-32', 'pr_book_appointment edge: 15:15 starts exactly when the 75-minute booking ends', 'NOTNULL', CASE WHEN v_b7 IS NOT NULL THEN 'NOTNULL' ELSE 'NULL' END);

  -- Transaction test: the booking row and the first service line are written, then service 9999 fails.
  SELECT COUNT(*) INTO v_before FROM booking;
  expect_error('B-40', 'pr_book_appointment invalid: second service 9999 does not exist', -20003, book_block(TO_CHAR(v_new_client), '4', '1,9999', '1', '11:00'));
  SELECT COUNT(*) INTO v_after FROM booking;
  log_result('B-41', 'ROLLBACK TO SAVEPOINT: failed booking left no booking row', TO_CHAR(v_before), TO_CHAR(v_after));
  SELECT COUNT(*) INTO v_num FROM booking_service WHERE booking_id NOT IN (SELECT booking_id FROM booking);
  log_result('B-42', 'ROLLBACK TO SAVEPOINT: no orphan service lines left behind', '0', TO_CHAR(v_num));
  SELECT COUNT(*) INTO v_after FROM booking WHERE stylist_id = 4 AND booking_date = v_tomorrow;
  log_result('B-43', 'ROLLBACK TO SAVEPOINT: stylist 4 has nothing tomorrow', '0', TO_CHAR(v_after));

  ------------------------------------------------------------------ pr_complete_appointment / pr_cancel_appointment
  v_p1 := add_booking(5, -1, '10:00', 'BOOKED');
  pr_complete_appointment(v_p1);
  SELECT status INTO v_txt FROM booking WHERE booking_id = v_p1;
  log_result('D-01', 'pr_complete_appointment: yesterday BOOKED becomes COMPLETED', 'COMPLETED', v_txt);
  v_today := add_booking(5, 0, '15:00', 'BOOKED');
  pr_complete_appointment(v_today);
  SELECT status INTO v_txt FROM booking WHERE booking_id = v_today;
  log_result('D-02', 'pr_complete_appointment edge: an appointment dated today can be completed', 'COMPLETED', v_txt);
  expect_error('D-03', 'pr_complete_appointment invalid: already COMPLETED', -20004, 'BEGIN pr_complete_appointment(' || v_p1 || '); END;');
  expect_error('D-04', 'pr_complete_appointment invalid: appointment is tomorrow', -20004, 'BEGIN pr_complete_appointment(' || v_b1 || '); END;');
  expect_error('D-05', 'pr_complete_appointment invalid: booking 999999 does not exist', -20003, 'BEGIN pr_complete_appointment(999999); END;');

  pr_cancel_appointment(v_b3, v_prev);
  log_result('D-10', 'pr_cancel_appointment: OUT parameter returns the previous status', 'BOOKED', v_prev);
  SELECT status INTO v_txt FROM booking WHERE booking_id = v_b3;
  log_result('D-11', 'pr_cancel_appointment: status is now CANCELLED', 'CANCELLED', v_txt);
  log_result('D-12', 'cancelling frees the slot: S2 tomorrow 10:00 is free again', 'Y', fn_is_stylist_available(2, v_tomorrow, '10:00', 30));
  expect_error('D-13', 'pr_cancel_appointment invalid: already CANCELLED', -20004, 'DECLARE s VARCHAR2(10); BEGIN pr_cancel_appointment(' || v_b3 || ', s); END;');
  v_p2 := add_booking(5, -1, '12:00', 'BOOKED');
  expect_error('D-14', 'pr_cancel_appointment invalid: BOOKED but dated yesterday', -20004, 'DECLARE s VARCHAR2(10); BEGIN pr_cancel_appointment(' || v_p2 || ', s); END;');
  expect_error('D-15', 'pr_cancel_appointment invalid: booking 999999 does not exist', -20003, 'DECLARE s VARCHAR2(10); BEGIN pr_cancel_appointment(999999, s); END;');

  ------------------------------------------------------------------ pr_record_payment
  v_amt := NULL;
  pr_record_payment(v_p1, 'cash', v_amt, v_pay);
  log_result('P-01', 'pr_record_payment: IN OUT amount NULL pays the whole balance (50)', '50', TO_CHAR(v_amt));
  log_result('P-02', 'pr_record_payment: OUT payment id returned', 'NOTNULL', CASE WHEN v_pay IS NOT NULL THEN 'NOTNULL' ELSE 'NULL' END);
  expect_error('P-03', 'pr_record_payment invalid: booking is already fully paid', -20006, pay_block(TO_CHAR(v_p1), 'CASH', '10'));

  v_p3 := add_booking(5, -1, '14:00', 'BOOKED');
  pr_complete_appointment(v_p3);
  v_amt := 20;
  pr_record_payment(v_p3, 'MOBILE_MONEY', v_amt, v_pay);
  log_result('P-10', 'pr_record_payment: part payment of 20 on a total of 50', '20', TO_CHAR(v_amt));
  expect_error('P-11', 'pr_record_payment invalid: 40 is more than the balance of 30', -20006, pay_block(TO_CHAR(v_p3), 'CASH', '40'));
  expect_error('P-12', 'pr_record_payment invalid: amount 0', -20006, pay_block(TO_CHAR(v_p3), 'CASH', '0'));
  expect_error('P-13', 'pr_record_payment invalid: negative amount', -20006, pay_block(TO_CHAR(v_p3), 'CASH', '-5'));
  v_amt := 30;
  pr_record_payment(v_p3, 'CARD', v_amt, v_pay);
  log_result('P-14', 'pr_record_payment edge: exactly the balance (30) is accepted', '30', TO_CHAR(v_amt));
  SELECT SUM(amount) INTO v_num FROM payment WHERE booking_id = v_p3;
  log_result('P-15', 'payments of the booking add up to its total', '50', TO_CHAR(v_num));
  expect_error('P-16', 'pr_record_payment invalid: 1 more after full payment', -20006, pay_block(TO_CHAR(v_p3), 'CASH', '1'));
  expect_error('P-17', 'pr_record_payment invalid: unknown method BITCOIN', -20008, pay_block(TO_CHAR(v_p3), 'BITCOIN', '10'));
  expect_error('P-18', 'pr_record_payment invalid: booking is only BOOKED', -20004, pay_block(TO_CHAR(v_b1), 'CASH', NULL));
  expect_error('P-19', 'pr_record_payment invalid: booking is CANCELLED', -20004, pay_block(TO_CHAR(v_b3), 'CASH', NULL));
  expect_error('P-20', 'pr_record_payment invalid: booking 999999 does not exist', -20003, pay_block('999999', 'CASH', NULL));

  ------------------------------------------------------------------ package salonease_pkg
  SELECT NVL(SUM(amount), 0) INTO v_num FROM payment WHERE TO_CHAR(paid_on, 'YYYY-MM') = '2018-03';
  log_result('K-01', 'fn_month_revenue: 2018-03 equals SUM(amount) of that month', TO_CHAR(v_num), TO_CHAR(salonease_pkg.fn_month_revenue('2018-03')));
  log_result('K-02', 'fn_month_revenue edge: a month with no payments is 0', '0', TO_CHAR(salonease_pkg.fn_month_revenue('2030-01')));
  expect_error('K-03', 'fn_month_revenue invalid: month 13', -20008, q'[DECLARE n NUMBER; BEGIN n := salonease_pkg.fn_month_revenue('2018-13'); END;]');
  expect_error('K-04', 'fn_month_revenue invalid: text abc', -20008, q'[DECLARE n NUMBER; BEGIN n := salonease_pkg.fn_month_revenue('abc'); END;]');

  v_c1 := add_booking(5, -2, '09:00', 'BOOKED');
  v_c2 := add_booking(5, -3, '09:00', 'BOOKED');
  v_c3 := add_booking(5, 0, '16:00', 'BOOKED');
  SELECT COUNT(*) INTO v_exp FROM booking WHERE status = 'BOOKED' AND booking_date < TRUNC(SYSDATE);
  salonease_pkg.pr_close_past_bookings(SYSDATE, v_closed);
  log_result('K-10', 'pr_close_past_bookings: every past BOOKED row is closed (count matches)', TO_CHAR(v_exp), TO_CHAR(v_closed));
  SELECT status INTO v_txt FROM booking WHERE booking_id = v_c1;
  log_result('K-11', 'pr_close_past_bookings: a past BOOKED row becomes NO_SHOW', 'NO_SHOW', v_txt);
  SELECT status INTO v_txt FROM booking WHERE booking_id = v_c3;
  log_result('K-12', 'pr_close_past_bookings edge: a BOOKED row dated today is NOT closed', 'BOOKED', v_txt);
  salonease_pkg.pr_close_past_bookings(SYSDATE, v_closed);
  log_result('K-13', 'pr_close_past_bookings: running it again closes nothing (0)', '0', TO_CHAR(v_closed));
  expect_error('K-14', 'pr_close_past_bookings invalid: NULL date', -20008, q'[DECLARE c PLS_INTEGER; BEGIN salonease_pkg.pr_close_past_bookings(NULL, c); END;]');

  expect_ok('K-20', 'pr_print_daily_revenue: prints 2018-03-01 to 2018-03-14 without error', q'[BEGIN salonease_pkg.pr_print_daily_revenue(DATE '2018-03-01', DATE '2018-03-14'); END;]');
  expect_error('K-21', 'pr_print_daily_revenue invalid: first date after the second', -20008, q'[BEGIN salonease_pkg.pr_print_daily_revenue(DATE '2018-03-14', DATE '2018-03-01'); END;]');

  ------------------------------------------------------------------ everything is undone
  ROLLBACK;
  SELECT COUNT(*) INTO v_after FROM booking;
  log_result('Z-01', 'after ROLLBACK: booking row count is as before the tests', TO_CHAR(v_booking_0), TO_CHAR(v_after));
  SELECT COUNT(*) INTO v_after FROM booking_service;
  log_result('Z-02', 'after ROLLBACK: booking_service row count is as before', TO_CHAR(v_bs_0), TO_CHAR(v_after));
  SELECT COUNT(*) INTO v_after FROM payment;
  log_result('Z-03', 'after ROLLBACK: payment row count is as before', TO_CHAR(v_payment_0), TO_CHAR(v_after));
  SELECT COUNT(*) INTO v_after FROM client;
  log_result('Z-04', 'after ROLLBACK: client row count is as before', TO_CHAR(v_client_0), TO_CHAR(v_after));
  SELECT status INTO v_txt FROM stylist WHERE stylist_id = 6;
  log_result('Z-05', 'after ROLLBACK: stylist S6 is ACTIVE', 'ACTIVE', v_txt);

  DBMS_OUTPUT.PUT_LINE(RPAD('-', 140, '-'));
  DBMS_OUTPUT.PUT_LINE('TOTAL: ' || (v_pass + v_fail) || ' tests | PASS ' || v_pass || ' | FAIL ' || v_fail);
END;
/

SPOOL OFF
