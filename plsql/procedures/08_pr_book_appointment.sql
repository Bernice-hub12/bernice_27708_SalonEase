-- ============================================================
-- Script   : 08_pr_book_appointment.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Procedure: book an appointment with one or more services (reception task).
-- Parameters: 6 IN (the services come as a list of ids), 1 OUT (the new booking id).
-- ONE UNIT OF WORK: the booking row and all its service lines are saved together or not at all.
--   SAVEPOINT first; on ANY error ROLLBACK TO that savepoint, so nothing is left half-saved.
-- The services are read one by one, so the total duration (needed for opening hours and for the double-booking
-- check) is known only after the lines are written; that is why the time rules are checked at the end and the
-- savepoint undoes the inserts when a rule fails.
-- The procedure does not COMMIT: the calling program decides.


CREATE OR REPLACE PROCEDURE pr_book_appointment (
  p_client_id    IN  booking.client_id%TYPE,
  p_stylist_id   IN  booking.stylist_id%TYPE,
  p_service_ids  IN  sys.odcinumberlist,
  p_booking_date IN  booking.booking_date%TYPE,
  p_start_time   IN  booking.start_time%TYPE,
  p_booking_id   OUT booking.booking_id%TYPE
)
IS
  v_count          PLS_INTEGER;
  v_stylist_status stylist.status%TYPE;
  v_service_id     service.service_id%TYPE;
  v_price          service.price%TYPE;
  v_line_minutes   service.duration_min%TYPE;
  v_total_minutes  PLS_INTEGER := 0;
BEGIN
  SAVEPOINT sp_book_appointment;
  p_booking_id := NULL;

  IF p_service_ids IS NULL OR p_service_ids.COUNT = 0 THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_input, 'Choose at least one service.');
  END IF;
  IF p_booking_date IS NULL THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_input, 'The appointment date is required.');
  END IF;

  v_count := fn_time_to_min(p_start_time);               -- stops early on an unreadable time

  SELECT COUNT(*) INTO v_count FROM client WHERE client_id = p_client_id;
  IF v_count = 0 THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_not_found, 'Client ' || p_client_id || ' does not exist.');
  END IF;

  BEGIN
    SELECT status INTO v_stylist_status FROM stylist WHERE stylist_id = p_stylist_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_not_found, 'Stylist ' || p_stylist_id || ' does not exist.');
  END;
  IF v_stylist_status <> salonease_pkg.gc_stylist_active THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_stylist_inactive,
      'Stylist ' || p_stylist_id || ' is not active and cannot take bookings.');
  END IF;

  INSERT INTO booking (client_id, stylist_id, booking_date, start_time, status)
  VALUES (p_client_id, p_stylist_id, TRUNC(p_booking_date), p_start_time, salonease_pkg.gc_status_booked)
  RETURNING booking_id INTO p_booking_id;

  FOR i IN 1 .. p_service_ids.COUNT LOOP
    v_service_id := p_service_ids(i);
    v_price      := fn_get_service_price(v_service_id);   -- -20003 if the service does not exist

    SELECT duration_min INTO v_line_minutes FROM service WHERE service_id = v_service_id;

    INSERT INTO booking_service (booking_id, service_id, unit_price)
    VALUES (p_booking_id, v_service_id, v_price);

    v_total_minutes := v_total_minutes + v_line_minutes;
  END LOOP;

  IF fn_is_valid_booking_time(p_booking_date, p_start_time, v_total_minutes) = 'N' THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_time,
      'The appointment must be in the future and finish inside opening hours ('
      || TO_CHAR(TRUNC(salonease_pkg.gc_open_minute / 60), 'FM00') || ':' || TO_CHAR(MOD(salonease_pkg.gc_open_minute, 60), 'FM00')
      || '-'
      || TO_CHAR(TRUNC(salonease_pkg.gc_close_minute / 60), 'FM00') || ':' || TO_CHAR(MOD(salonease_pkg.gc_close_minute, 60), 'FM00')
      || '). These services need ' || v_total_minutes || ' minutes.');
  END IF;

  IF fn_is_stylist_available(p_stylist_id, p_booking_date, p_start_time, v_total_minutes, p_booking_id) = 'N' THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_unavailable,
      'Stylist ' || p_stylist_id || ' is already booked at that time. Choose another time or stylist.');
  END IF;
EXCEPTION
  WHEN DUP_VAL_ON_INDEX THEN                              -- pk_booking_service: same service listed twice
    ROLLBACK TO sp_book_appointment;
    p_booking_id := NULL;
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_duplicate, 'The same service is listed twice in one booking.');
  WHEN OTHERS THEN
    ROLLBACK TO sp_book_appointment;                      -- undo the booking row and every service line
    p_booking_id := NULL;
    RAISE;                                                -- the caller sees the original message
END pr_book_appointment;
/
SHOW ERRORS
