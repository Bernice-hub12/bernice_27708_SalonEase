-- ============================================================
-- Script   : 04_fn_is_stylist_available.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Function (validation): 'Y' if the stylist has no other appointment overlapping
-- [p_start_time, p_start_time + p_duration_min) on p_date; otherwise 'N'.
-- An existing appointment lasts as long as the total duration of its services. CANCELLED ones free the slot.
-- Two appointments that only touch (one ends at 10:30, the next starts at 10:30) do NOT overlap.
-- p_ignore_booking_id lets a booking be checked against the others, not against itself.
-- Called from: pr_book_appointment and the APEX booking page (to show free times).


CREATE OR REPLACE FUNCTION fn_is_stylist_available (
  p_stylist_id        IN booking.stylist_id%TYPE,
  p_date              IN DATE,
  p_start_time        IN booking.start_time%TYPE,
  p_duration_min      IN service.duration_min%TYPE,
  p_ignore_booking_id IN booking.booking_id%TYPE DEFAULT NULL
) RETURN VARCHAR2
IS
  v_start     PLS_INTEGER;
  v_end       PLS_INTEGER;
  v_conflicts PLS_INTEGER;
BEGIN
  IF p_stylist_id IS NULL OR p_date IS NULL OR p_duration_min IS NULL THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_input,
      'Stylist, date and duration are needed to check availability.');
  END IF;

  v_start := fn_time_to_min(p_start_time);
  v_end   := v_start + p_duration_min;

  SELECT COUNT(*)
    INTO v_conflicts
    FROM booking b
    JOIN (SELECT bs.booking_id, SUM(sv.duration_min) AS total_min
            FROM booking_service bs
            JOIN service sv ON sv.service_id = bs.service_id
           GROUP BY bs.booking_id) d
      ON d.booking_id = b.booking_id
   WHERE b.stylist_id   = p_stylist_id
     AND b.booking_date >= TRUNC(p_date)
     AND b.booking_date <  TRUNC(p_date) + 1
     AND b.status      <> salonease_pkg.gc_status_cancelled
     AND (p_ignore_booking_id IS NULL OR b.booking_id <> p_ignore_booking_id)
     AND TO_NUMBER(SUBSTR(b.start_time, 1, 2)) * 60 + TO_NUMBER(SUBSTR(b.start_time, 4, 2)) < v_end
     AND TO_NUMBER(SUBSTR(b.start_time, 1, 2)) * 60 + TO_NUMBER(SUBSTR(b.start_time, 4, 2)) + d.total_min > v_start;

  RETURN CASE WHEN v_conflicts = 0 THEN 'Y' ELSE 'N' END;
END fn_is_stylist_available;
/
SHOW ERRORS
