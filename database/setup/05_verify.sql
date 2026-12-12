-- ============================================================
-- Script   : 05_verify.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : III - Database (PDB) Creation
-- ============================================================
-- Run as: bernice_admin connected to your PDB. Spool the output as evidence.
SET LINESIZE 220 PAGESIZE 100
COL pdb_name FORMAT A34
COL tablespace_name FORMAT A18
COL file_name FORMAT A60
COL username FORMAT A16
SPOOL ../../screenshots/05_verify_output.txt

PROMPT === Who and where, and when ===
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_time
FROM dual;

PROMPT === 1. The PDB exists and is open (run from the root, or see v$pdbs) ===
SELECT name, open_mode FROM v$pdbs;

PROMPT === 2. Admin user: default and temporary tablespace ===
SELECT username, default_tablespace, temporary_tablespace
FROM dba_users WHERE username = 'BERNICE_ADMIN';

PROMPT === 3a. Data and index tablespaces: size, autoextend, maximum ===
SELECT tablespace_name, file_name,
       bytes/1024/1024 AS size_mb, autoextensible,
       increment_by * (SELECT value FROM v$parameter WHERE name='db_block_size') / 1024 / 1024 AS next_mb,
       maxbytes/1024/1024 AS max_mb
FROM dba_data_files
WHERE tablespace_name IN ('SALONEASE_DATA','SALONEASE_IDX');

PROMPT === 3b. Temporary tablespace ===
SELECT tablespace_name, file_name,
       bytes/1024/1024 AS size_mb, autoextensible,
       increment_by * (SELECT value FROM v$parameter WHERE name='db_block_size') / 1024 / 1024 AS next_mb,
       maxbytes/1024/1024 AS max_mb
FROM dba_temp_files
WHERE tablespace_name = 'SALONEASE_TEMP';

PROMPT === 3c. Quotas of the admin user ===
SELECT tablespace_name, max_bytes, DECODE(max_bytes,-1,'UNLIMITED','LIMITED') AS quota
FROM dba_ts_quotas WHERE username = 'BERNICE_ADMIN';

PROMPT === 4. Archive log mode ===
SELECT name, log_mode FROM v$database;

SPOOL OFF
