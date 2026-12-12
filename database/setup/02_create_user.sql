-- ============================================================
-- Script   : 02_create_user.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : III - Database (PDB) Creation
-- ============================================================
-- Run as: SYSDBA, then switch into YOUR PDB.
-- The admin user bernice_admin was created together with the PDB in script 01
-- (Oracle requires an ADMIN USER in CREATE PLUGGABLE DATABASE). Here we give it the DBA role
-- and prove we can connect to the PDB with it.

ALTER SESSION SET CONTAINER = wed_27708_bernice_salonease_db;
SHOW CON_NAME

-- Safe to re-run: create the user only if it does not exist.
DECLARE
  n NUMBER;
BEGIN
  SELECT COUNT(*) INTO n FROM dba_users WHERE username = 'BERNICE_ADMIN';
  IF n = 0 THEN
    EXECUTE IMMEDIATE 'CREATE USER bernice_admin IDENTIFIED BY bernice';
  END IF;
END;
/

GRANT DBA TO bernice_admin;
GRANT CREATE SESSION TO bernice_admin;

-- Lab-only password (same as first name). Never do this on a real system.
-- If your server refuses a short password (password verify function), run:
--   ALTER PROFILE DEFAULT LIMIT PASSWORD_VERIFY_FUNCTION NULL;   -- lab only, as SYSDBA in the PDB
-- and then: ALTER USER bernice_admin IDENTIFIED BY bernice;

-- Connect as the new user (take a screenshot of this):
CONNECT bernice_admin/bernice@localhost:1521/wed_27708_bernice_salonease_db
SHOW USER
SHOW CON_NAME
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb,
       SYS_CONTEXT('USERENV','SESSION_USER') AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_time
FROM dual;
-- If your listener uses another host/port/service name, change the connect string.
