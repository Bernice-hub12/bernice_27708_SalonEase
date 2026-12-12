-- ============================================================
-- Script   : 11_pr_record_payment.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Procedure: record a payment for a completed appointment. Parameters: 2 IN, 1 IN OUT, 1 OUT.
--   p_amount is IN OUT: send NULL to pay the whole remaining balance; the procedure writes back the amount
--   it actually recorded. Send a number for a part payment (for example a deposit).
-- Rules: only a COMPLETED appointment can be paid (so never a cancelled or no-show one); the amount must be
-- above zero and not above the balance (total of the services minus payments already made).
-- ONE UNIT OF WORK: SAVEPOINT first, ROLLBACK TO it on any error. The booking row is locked (FOR UPDATE)
-- so two payments cannot both pass the balance check at the same time.
-- The procedure does not COMMIT: the calling program decides.


CREATE OR REPLACE PROCEDURE pr_record_payment (
  p_booking_id IN     payment.booking_id%TYPE,
  p_method     IN     payment.method%TYPE,
  p_amount     IN OUT payment.amount%TYPE,
  p_payment_id OUT    payment.payment_id%TYPE
)
IS
  v_method  payment.method%TYPE;
  v_status  booking.status%TYPE;
  v_total   NUMBER;
  v_paid    NUMBER;
  v_balance NUMBER;
BEGIN
  SAVEPOINT sp_record_payment;
  p_payment_id := NULL;

  v_method := UPPER(TRIM(p_method));
  IF v_method IS NULL OR INSTR(salonease_pkg.gc_payment_methods, ',' || v_method || ',') = 0 THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_input,
      'The payment method must be CASH, MOBILE_MONEY or CARD.');
  END IF;

  SELECT status INTO v_status FROM booking WHERE booking_id = p_booking_id FOR UPDATE;

  IF v_status <> salonease_pkg.gc_status_completed THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_status,
      'A payment is only accepted for a COMPLETED appointment. Booking ' || p_booking_id || ' is ' || v_status || '.');
  END IF;

  v_total := fn_calc_booking_total(p_booking_id);
  SELECT NVL(SUM(amount), 0) INTO v_paid FROM payment WHERE booking_id = p_booking_id;
  v_balance := v_total - v_paid;

  IF v_balance <= 0 THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_payment,
      'Booking ' || p_booking_id || ' is already fully paid.');
  END IF;

  IF p_amount IS NULL THEN
    p_amount := v_balance;                                -- pay everything that is left
  ELSIF p_amount <= 0 THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_payment, 'The payment amount must be greater than zero.');
  ELSIF p_amount > v_balance THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_payment,
      'The amount ' || p_amount || ' is more than the balance of ' || v_balance || ' for booking ' || p_booking_id || '.');
  END IF;

  INSERT INTO payment (booking_id, amount, method)
  VALUES (p_booking_id, p_amount, v_method)
  RETURNING payment_id INTO p_payment_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_record_payment;
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_not_found, 'Booking ' || p_booking_id || ' does not exist.');
  WHEN OTHERS THEN
    ROLLBACK TO sp_record_payment;
    p_payment_id := NULL;
    RAISE;
END pr_record_payment;
/
SHOW ERRORS
