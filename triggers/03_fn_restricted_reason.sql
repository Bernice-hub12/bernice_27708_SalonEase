-- ============================================================
-- Script   : 03_fn_restricted_reason.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : VI - Advanced Programming and Auditing
-- ============================================================
-- TASK 2: functions that decide whether a day is restricted. Run after 02 (they use the package clock).
--
-- fn_restricted_reason: returns the REASON a day is restricted, or NULL when employees may change data.
--   * PUBLIC HOLIDAY: the date is in HOLIDAYS and inside the rule window, which is the CURRENT month plus the
--     UPCOMING month (first day of this month up to the last day of next month). The window keeps far-away or
--     tentative entries from taking effect early; a holiday starts to count when its month is the current or upcoming one.
--   * WEEKDAY: Monday to Friday. Computed from the week start (ISO), so it works in any NLS language.
--   With no argument it judges "today" (the real date, or the test date). A holiday is reported before a weekday.
--
-- fn_upcoming_holiday_count: how many holidays fall in the UPCOMING month (the calendar month after the month of p_date).
--   ADD_MONTHS rolls December into January of the next year, so month and year ends need no special code.


CREATE OR REPLACE FUNCTION fn_restricted_reason (
  p_date IN DATE DEFAULT NULL
) RETURN VARCHAR2
IS
  v_today   DATE := salonease_rule_pkg.fn_today;
  v_date    DATE := TRUNC(NVL(p_date, salonease_rule_pkg.fn_today));
  v_holiday holidays.holiday_name%TYPE;
BEGIN
  BEGIN
    SELECT holiday_name
      INTO v_holiday
      FROM holidays
     WHERE holiday_date = v_date
       AND holiday_date >= TRUNC(v_today, 'MM')                    -- first day of the current month
       AND holiday_date <  ADD_MONTHS(TRUNC(v_today, 'MM'), 2);    -- up to the end of the upcoming month
  EXCEPTION
    WHEN NO_DATA_FOUND THEN v_holiday := NULL;
  END;

  IF v_holiday IS NOT NULL THEN
    RETURN 'PUBLIC HOLIDAY (' || v_holiday || ', ' || TO_CHAR(v_date, 'YYYY-MM-DD') || ')';
  END IF;

  IF v_date - TRUNC(v_date, 'IW') <= 4 THEN                        -- 0 = Monday ... 4 = Friday
    RETURN 'WEEKDAY (' || TO_CHAR(v_date, 'FMDay', 'NLS_DATE_LANGUAGE=ENGLISH') || ' ' || TO_CHAR(v_date, 'YYYY-MM-DD') || ')';
  END IF;

  RETURN NULL;                                                     -- Saturday or Sunday, not a holiday
END fn_restricted_reason;
/
SHOW ERRORS

CREATE OR REPLACE FUNCTION fn_upcoming_holiday_count (
  p_date IN DATE DEFAULT NULL
) RETURN NUMBER
IS
  v_month_start DATE := TRUNC(NVL(p_date, salonease_rule_pkg.fn_today), 'MM');
  v_count       NUMBER;
BEGIN
  SELECT COUNT(*)
    INTO v_count
    FROM holidays
   WHERE holiday_date >= ADD_MONTHS(v_month_start, 1)
     AND holiday_date <  ADD_MONTHS(v_month_start, 2);
  RETURN v_count;
END fn_upcoming_holiday_count;
/
SHOW ERRORS
