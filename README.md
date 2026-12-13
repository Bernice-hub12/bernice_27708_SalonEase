# SalonEase: Salon Appointment and Management System

**Names:** IGIRANEZA Bernice Gentille | **ID:** 27708
**Course:** INSY 8311 – Database Development with PL/SQL | **Instructor:** Eric Maniraguha
**Institution:** Adventist University of Central Africa (AUCA), Faculty of Information Technology
**Academic year:** 2026–2027, Semester I | **Capstone:** Final Exam (/40)

---

## 1. Problem statement

Many small salons still run on paper notebooks. Customers phone or walk in, and the receptionist writes a name and a time in a book. This causes four recurring problems:

- Two customers are booked with the same stylist at the same time (double booking).
- Customer, service and payment records are scattered and easy to lose.
- The owner cannot quickly tell how much the salon earned today or this month.
- Nobody can see which services are most popular, or how many appointments are cancelled or missed.

SalonEase puts customers, stylists, services, appointments and payments into one Oracle database, with business rules enforced by PL/SQL, so the salon stays organised and the owner can see how the business is doing.

## 2. Objectives

**Main objective:** Design and build an Oracle PL/SQL database system that manages salon appointments, services and payments, prevents double booking, and reports revenue and service demand.

**Specific objectives:**
1. Model the salon booking process (register client → choose service → choose stylist → pick date and time → complete service → record payment) as a BPMN/UML swimlane diagram.
2. Design a normalized (3NF) database for clients, stylists, services, appointments and payments, loaded with real data.
3. Implement PL/SQL procedures, functions, cursors, a package and triggers that prevent double booking, calculate totals, and record completed and cancelled appointments.
4. Build an interactive layer (user interface + dashboard) on the Oracle database for daily and monthly revenue, bookings and popular services.
5. Record every important change in an audit log.

## 3. Proposed solution: three connected parts

| Part | What it does | Tool |
|---|---|---|
| **User interface (UI)** | Salon staff register clients, book appointments, manage services and record payments. Every action calls a PL/SQL procedure. | Oracle APEX |
| **Database** | Stores clients, stylists, services, appointments and payments. Triggers and procedures enforce the business rules. | Oracle Database (PDB) + PL/SQL |
| **Dashboard** | Shows daily bookings, monthly revenue, appointment statistics and popular services from live data. | Oracle APEX charts (reads database views) |

Business rules stay in PL/SQL. APEX only displays data and calls procedures.

## 4. Data source

- **Main dataset:** Hair Salon No-Show Dataset, Kaggle (author: frederickferguson), from a hair salon in Toronto, March to July 2018.
  Link: (https://www.kaggle.com/datasets/frederickferguson/hair-salon-no-show-data-set?)
- **File:** `data/hair_salon_no_show_wrangled_df.csv`: **1,952 booking records, 22 columns**, 224 no-shows (11.5%). No client names, phone numbers or dates; stylist first names are replaced with codes in the database.
- **Licence:** CC0: Public Domain
- **Supplement:** a simple survey of salons in Kigali for services and prices, and generated sample records (clients, dates, payments), each labelled in `data/README.md`.

See `data/README.md` for the full column list and how each column maps to the planned tables.

## 5. Innovation

A web app on top of the live Oracle database. The screen depends on who logs in: receptionist (register client, book, complete or cancel, record payment), manager (revenue, popular services, bookings by status) and auditor (audit summary and the latest audit_log rows). Every action calls a PL/SQL procedure, and Oracle's error message (for example a denied weekday action) is shown to the user. Details, code walk-through: innovation/README.md.

## 6. Database Design

Business process: see section 8. ERD: docs/design/erd.png. Data dictionary: docs/design/data_dictionary2.md. Normalization: docs/design/normalization.md.

Tables: client, stylist, service_category, service, booking, booking_service, payment, previous_visit, client_history. Loaded: 1,952 bookings, about 700 generated clients, 8 services, 7 stylists, about 1,700 payments.


## 7. Planned PL/SQL features

Procedures: pr_register_client, pr_book_appointment, pr_complete_appointment, pr_cancel_appointment, pr_record_payment, pr_search_clients.
Functions: fn_time_to_min, fn_is_valid_booking_time, fn_is_stylist_available, fn_calc_booking_total, fn_get_service_price, fn_restricted_reason, fn_upcoming_holiday_count.
Packages: salonease_pkg (revenue, closing past bookings with a cursor, BULK COLLECT and FORALL) and salonease_rule_pkg (the weekday/holiday rule and audit logging).
Window functions: plsql/analytics/ (RANK, running SUM, LAG, ROW_NUMBER).
Triggers: 8 statement-level triggers, one compound trigger on booking, and a trigger that protects audit_log.
Rule: INSERT, UPDATE and DELETE on protected tables are denied Monday to Friday and on holidays (current and next month). Every attempt, allowed or denied, is written to audit_log by an autonomous transaction.
Security: roles salonease_employee_role, salonease_manager_role, salonease_auditor_role with least privilege; bind variables, a whitelisted sort word and escaped wildcards in pr_search_clients.
Tests: tests/ (98 checks passed).

**8. Phase I – Business Process Modeling**

**1. The business process**
Process: Appointment booking, service delivery and payment (booking-to-payment).
Purpose. To manage a client's visit from the first request to the final payment in one controlled flow, so
every booking, cancellation and payment is stored in the Oracle database instead of a paper notebook.
Objectives
• Register clients once and reuse their records.
• Let the client choose a service, a stylist, and a date and time that are really available.
• Prevent double booking and bookings in the past or outside opening hours.
• Record each completed service and its payment in the database.
• Keep an audit trail of every important change.
Expected outcome. Every request ends with a completed service and a recorded payment, stored in the
database and available for reports. If no suitable slot is free, the client chooses another date and time
until one is found.
Problem it addresses. The salon currently uses paper notebooks, which causes double booking,
scattered client, service and payment records, no quick view of daily or monthly earnings, and no view
of popular services or cancellations.
Why it matters to the salon
• It is where revenue is created: every payment comes from this process.
• It protects income: a double booking or a forgotten cancellation wastes a stylist's time. 
• It produces the data for management reports: daily bookings, monthly revenue, and popular services.

2. Modelling tool used was canva.
3. The published diagram link: https://canva.link/dma9gyvf7yfrm6q
4. A link to the supporting explanation document: docs/business_process/business-process_explanation

## 9. How to run (step by step)
Setup (SYSDBA, CDB): database/setup/01_create_pdb.sql, then 02_create_user.sql, 03_tablespaces.sql, 04_archive_log.sql, 05_verify.sql, 06_em_express.sql.
Connected as bernice_admin to wed_27708_bernice_salonease_db.
Tables: database/ddl/01_create_tables.sql, 02_constraints.sql, 03_indexes.sql, 04_views.sql.
Data: load the CSV with SQL*Loader (database/dml/05_staging_load.ctl) or 05_staging_load.sql, then 06_clean.sql, 07_load_tables.sql, 10_validation.sql.
Logic: plsql/functions/*, then plsql/packages/01_salonease_pkg_spec.sql, plsql/procedures/*, plsql/packages/12_salonease_pkg_body.sql.
Rules and auditing: plsql/triggers/01 to 06 in order.
Security: security/07_pr_search_clients.sql, then security/08_security_roles_users.sql (use your own passwords).
Tests: tests/14_compile_check.sql, then tests/15_phase5_tests.sql.
App: see innovation/README.md: pip install -r requirements.txt, copy .env.example, streamlit run app.py.

## 10. Data pipeline, challenges and future work

Data pipeline

Stages: (1) Kaggle source, (2) quality check and design, (3) database, (4) cleaning and loading, (5) business logic, (6) rules, security and auditing, (7) innovation, (8) final results.

Challenges (rewrite in your own words before submitting):

The dataset has no client names, phone numbers or dates, so clients, dates and payments had to be generated and labelled.
The business rule needs a test date to be demonstrated on any day of the week; salonease_rule_pkg.pr_set_test_date solves this.
Audit rows must survive a rollback, which needs an autonomous transaction.

Future work: SMS reminders, no-show prediction using the dataset, online booking, cloud deployment.

## 11. References (APA)

Fadil, N. F. N. (2025). *E-appointment system development for small business: Case study of Jajja Chinta Hair Salon using Shneiderman's Eight Golden Rules theory* [Bachelor's project report, Universiti Teknologi MARA]. https://ir.uitm.edu.my/133935/1/133935.pdf

Fresha. (2026, February 2). *The hidden cost of cancellations: How no-shows are reshaping the beauty industry*. https://www.fresha.com/blog/cancellations-cost-study

Fresha. (n.d.). *Fresha: Booking platform for salons and spas* . https://www.fresha.com

frederickferguson. (n.d.). *Hair Salon No-Show Dataset*. Kaggle. https://www.kaggle.com/datasets/frederickferguson/hair-salon-no-show-data-set?

Lim, K. H., & Mat Nawi, R. (2023). Development of a web-based application to enhance salon management for L Six Hair Studio. *Applied Information Technology and Computer Science, 4*(2), 1768–1786. https://doi.org/10.30880/aitcs.2023.04.02.099

Nasir, M., Summerfield, N., Dag, A., & Oztekin, A. (2020). A service analytic approach to studying patient no-shows. *Service Business, 14*(2), 287–313. https://doi.org/10.1007/s11628-020-00415-8

Oracle. (n.d.). PL/SQL triggers. In *Database PL/SQL language reference* (Release 18). https://docs.oracle.com/en/database/oracle/oracle-database/18/lnpls/plsql-triggers.html

Yocale. (2025, January 22). *Unlocking insights: Booking behavior analysis*. https://www.yocale.com/blog/booking-behavior-analysis

Details, key findings and gaps for each source: `docs/research/research_log.md`.
