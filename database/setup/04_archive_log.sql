-- ============================================================
-- Script   : 04_archive_log.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : III - Database (PDB) Creation
-- ============================================================
-- Run as: SYSDBA in CDB$ROOT. Step 2 restarts the CDB: run it only on your own computer.

-- WHY ARCHIVE LOGGING CANNOT BE ENABLED FOR ONE PDB (3-5 lines):
-- Redo logs and archived redo logs belong to the whole container database (CDB): all PDBs
-- share one set of redo log files, one instance and one control file. A PDB has no redo of its
-- own, so ARCHIVELOG is a property of the CDB and can only be switched with the CDB mounted
-- (needs SYSDBA and a restart of the whole CDB, which would affect every other PDB).

-- 1) Check the current mode (screenshot this):
SELECT name, log_mode FROM v$database;
ARCHIVE LOG LIST

-- 2) ENABLE ARCHIVELOG - done ON MY OWN LOCAL INSTALLATION ONLY (laptop, Oracle 21c).
--    NEVER run this on the shared lab server: it restarts the whole CDB.
CONNECT / AS SYSDBA
SHUTDOWN IMMEDIATE
STARTUP MOUNT
ALTER DATABASE ARCHIVELOG;
ALTER DATABASE OPEN;
ALTER PLUGGABLE DATABASE ALL OPEN;
ALTER PLUGGABLE DATABASE wed_27708_bernice_salonease_db SAVE STATE;

-- 3) Show the new mode (screenshot this)
ARCHIVE LOG LIST
SELECT name, log_mode FROM v$database;
