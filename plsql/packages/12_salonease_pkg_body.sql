-- ============================================================
-- Script   : 12_salonease_pkg_body.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Package BODY. Run AFTER 01 (spec) because it implements what the spec promised.
-- Private (hidden) subprograms: lf_month_start and lp_print_line. Only the code inside this package can call them.
-- Explicit cursors: c_open_past (bulk process) and c_days (report).
-- BULK COLLECT ... LIMIT and FORALL: pr_close_past_bookings handles thousands of rows in batches of 100,
-- with one SQL call per batch instead of one per row.


CREATE OR REPLACE PACKAGE BODY salonease_pkg AS

  ---------------------------------------------------------------- private
  -- Turns 'YYYY-MM' into the first day of that month; anything else is an input error.
  FUNCTION lf_month_start (p_year_month IN VARCHAR2) RETURN DATE
  IS
  BEGIN
    IF p_year_month IS NULL OR NOT REGEXP_LIKE(p_year_month, '^[0-9]{4}-[0-9]{2}$') THEN
      RAISE_APPLICATION_ERROR(gc_err_invalid_input, 'x');
    END IF;
    RETURN TO_DATE(p_year_month || '-01', 'YYYY-MM-DD');   -- ORA-01843 if the month is 13, 00 ...
  EXCEPTION
    WHEN OTHERS THEN
      RAISE_APPLICATION_ERROR(gc_err_invalid_input,
        'The month "' || p_year_month || '" is not valid. Write it as YYYY-MM, for example 2018-03.');
  END lf_month_start;

  -- One formatted line of the revenue report.
  PROCEDURE lp_print_line (p_label IN VARCHAR2, p_payments IN NUMBER, p_revenue IN NUMBER)
  IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_label, 14) || LPAD(p_payments, 10) || LPAD(TO_CHAR(p_revenue, 'FM999G999G990D00'), 16));
  END lp_print_line;

  ---------------------------------------------------------------- public
  FUNCTION fn_month_revenue (p_year_month IN VARCHAR2) RETURN NUMBER
  IS
    v_start DATE := lf_month_start(p_year_month);
    v_total NUMBER;
  BEGIN
    SELECT NVL(SUM(amount), 0)
      INTO v_total
      FROM payment
     WHERE paid_on >= v_start
       AND paid_on <  ADD_MONTHS(v_start, 1);
    RETURN v_total;
  END fn_month_revenue;

  PROCEDURE pr_close_past_bookings (p_up_to IN DATE, p_closed OUT PLS_INTEGER)
  IS
    CURSOR c_open_past (cp_cutoff IN DATE) IS
      SELECT booking_id
        FROM booking
       WHERE status = gc_status_booked
         AND booking_date < cp_cutoff
       ORDER BY booking_id;

    TYPE t_id_tab IS TABLE OF booking.booking_id%TYPE;
    v_ids t_id_tab;
    c_batch_size CONSTANT PLS_INTEGER := 100;
  BEGIN
    SAVEPOINT sp_close_past;
    p_closed := 0;

    IF p_up_to IS NULL THEN
      RAISE_APPLICATION_ERROR(gc_err_invalid_input, 'The closing date is required.');
    END IF;

    OPEN c_open_past(TRUNC(p_up_to));
    LOOP
      FETCH c_open_past BULK COLLECT INTO v_ids LIMIT c_batch_size;
      EXIT WHEN v_ids.COUNT = 0;

      FORALL i IN 1 .. v_ids.COUNT
        UPDATE booking
           SET status = gc_status_no_show
         WHERE booking_id = v_ids(i)
           AND status = gc_status_booked;                 -- guard: skip a row someone changed meanwhile

      FOR i IN 1 .. v_ids.COUNT LOOP
        p_closed := p_closed + SQL%BULK_ROWCOUNT(i);
      END LOOP;
    END LOOP;
    CLOSE c_open_past;
  EXCEPTION
    WHEN OTHERS THEN
      IF c_open_past%ISOPEN THEN CLOSE c_open_past; END IF;
      ROLLBACK TO sp_close_past;
      p_closed := 0;
      RAISE;
  END pr_close_past_bookings;

  PROCEDURE pr_print_daily_revenue (p_from IN DATE, p_to IN DATE)
  IS
    CURSOR c_days (cp_from IN DATE, cp_to IN DATE) IS
      SELECT pay_date, payments, revenue
        FROM vw_daily_revenue
       WHERE pay_date BETWEEN cp_from AND cp_to
       ORDER BY pay_date;

    v_days     PLS_INTEGER := 0;
    v_payments NUMBER := 0;
    v_revenue  NUMBER := 0;
  BEGIN
    IF p_from IS NULL OR p_to IS NULL OR p_from > p_to THEN
      RAISE_APPLICATION_ERROR(gc_err_invalid_input, 'Give both dates, and the first date must not be after the second.');
    END IF;

    DBMS_OUTPUT.PUT_LINE(RPAD('Day', 14) || LPAD('Payments', 10) || LPAD('Revenue', 16));
    FOR r IN c_days(TRUNC(p_from), TRUNC(p_to)) LOOP
      lp_print_line(TO_CHAR(r.pay_date, 'YYYY-MM-DD'), r.payments, r.revenue);
      v_days     := v_days + 1;
      v_payments := v_payments + r.payments;
      v_revenue  := v_revenue + r.revenue;
    END LOOP;

    IF v_days = 0 THEN
      DBMS_OUTPUT.PUT_LINE('No payments between ' || TO_CHAR(p_from, 'YYYY-MM-DD') || ' and ' || TO_CHAR(p_to, 'YYYY-MM-DD') || '.');
    ELSE
      lp_print_line('TOTAL (' || v_days || ' days)', v_payments, v_revenue);
    END IF;
  END pr_print_daily_revenue;

END salonease_pkg;
/
SHOW ERRORS
