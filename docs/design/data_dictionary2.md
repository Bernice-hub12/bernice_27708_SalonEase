# Data dictionary (Phase IV: Oracle tables)

Student: IGIRANEZA Bernice Gentille, ID 27708, group C (Wednesday). Project: SalonEase.
ERD: `erd.png` (source `erd.dot`). Extends the Phase II logical dictionary with data types, constraints and reasons.
Naming: `pk_`, `fk_`, `uq_`, `ck_`, `nn_` (NOT NULL), `idx_`, `vw_`. NOT NULL constraints on the identity key columns (e.g. `nn_client_client_id`) and on the CLIENT_HISTORY totals are named the same way, even where the tables below list only the PK or CK.

## Where each table's data comes from
| Table | Rows (planned) | Source |
|---|---|---|
| STYLIST, SERVICE_CATEGORY | 7 and 3 | Dataset (stylist names replaced by codes). |
| PREVIOUS_VISIT | 1,003 | Dataset (bookings that have a previous visit). Its `receipt_total` is in the dataset's own money units (Toronto salon). |
| CLIENT_HISTORY | 1,952 | Dataset (running totals per booking). They are copied as recorded and are NOT recomputed from the generated clients. |
| BOOKING | 1,952 | Dataset (stylist, no-show status, recency) plus **generated** client, date and start time. The generated date always falls on the booking's real weekday. |
| CLIENT | about 700 | **Generated** (invented names and phone numbers; no real people). |
| SERVICE | 8 | Derived from the dataset: for each category the 25th, 50th and 75th percentile of single-service receipts (`last_receipt_tot` where `last_day_services` = 1). STYLE 50 / 60 / 82, COLOR 69 / 90 / 140, MISC 25 / 42 (MISC has too few single-service receipts for three levels). Service names are generic labels and durations are assumed, because the file has neither. Money units = the dataset's (Toronto salon). |
| BOOKING_SERVICE, PAYMENT | about 1,952 and about 1,700 | **Generated** from the booking and the service price. |

## Tables: purpose, normalization and keys
| Table | Purpose | 3NF argument | Key choice |
|---|---|---|---|
| CLIENT | One row per customer. | Name, phone and email depend only on `client_id`. Customer data was repeated per booking in a notebook, so it gets its own table. | Surrogate PK; `phone` and `email` UNIQUE (a customer is registered once). |
| STYLIST | One row per stylist or the house. | Code and status depend only on `stylist_id`. | Surrogate PK (names must not be keys); `stylist_code` UNIQUE. |
| SERVICE_CATEGORY | The 3 groups STYLE, COLOR, MISC. | Name depends only on `category_id`. | Surrogate PK; name UNIQUE. |
| SERVICE | The price list: one row per service. | Price and duration depend on the service; the category is a foreign key, not repeated text. | Surrogate PK; `service_name` UNIQUE. |
| BOOKING | One row per appointment (the main table). | Everything describes the booking itself. Category and weekday are NOT stored: category comes from the booked service and weekday from the date, so storing them would repeat a fact (transitive dependency). | Surrogate PK; `visit_id` UNIQUE (a previous visit belongs to at most one booking). |
| BOOKING_SERVICE | Which services are in a booking (junction table). | Resolves the many-to-many between BOOKING and SERVICE. `unit_price` depends on the whole key (this service in this booking) and keeps the price charged even if the price list changes. | Composite PK (`booking_id`, `service_id`): a service appears once per booking. |
| PAYMENT | Money received for a booking. | Every column depends on `payment_id`. | Surrogate PK. A booking can have more than one payment (for example a deposit). |
| PREVIOUS_VISIT | A returning client's earlier visit. | Removes the repeating group of `last_*` columns from the booking. | Surrogate PK in file order. |
| CLIENT_HISTORY | Running totals at the time of a booking. | Totals describe the client's account, not the booking: a transitive dependency moved out. | Surrogate PK; `booking_id` UNIQUE (one snapshot per booking). |

## CLIENT
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| client_id | NUMBER(10) | No | PK pk_client (identity) | Surrogate key for each customer. |
| first_name | VARCHAR2(50) | No | nn_client_first_name | The receptionist always asks for a name. |
| last_name | VARCHAR2(50) | No | nn_client_last_name | Needed to tell two clients with the same first name apart. |
| phone | VARCHAR2(15) | No | nn_client_phone; UQ uq_client_phone; CK ck_client_phone (9 to 14 digits, optional +) | Main contact and the way to recognise a returning client. Unique so a client is not registered twice. |
| email | VARCHAR2(100) | Yes | UQ uq_client_email; CK ck_client_email (contains @ and a dot) | Optional: many clients have no email. |
| registered_on | DATE | No | DEFAULT SYSDATE; nn_client_registered_on | Date the client was registered; filled automatically. |

## STYLIST
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| stylist_id | NUMBER(10) | No | PK pk_stylist (identity) | Surrogate key. |
| stylist_code | VARCHAR2(10) | No | nn_stylist_stylist_code; UQ uq_stylist_stylist_code; CK ck_stylist_stylist_code (S1 to S9 or HOUSE) | Anonymised code instead of the staff name. |
| status | VARCHAR2(10) | No | DEFAULT 'ACTIVE'; nn_stylist_status; CK ck_stylist_status (ACTIVE, INACTIVE) | A stylist who leaves is set INACTIVE, not deleted, because their bookings must stay. |

## SERVICE_CATEGORY
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| category_id | NUMBER(10) | No | PK pk_service_category (identity) | Surrogate key. |
| category_name | VARCHAR2(20) | No | nn_service_category_category_name; UQ uq_service_category_category_name; CK ck_service_category_category_name (STYLE, COLOR, MISC) | The group name from the dataset; limited to the three known values. |

## SERVICE
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| service_id | NUMBER(10) | No | PK pk_service (identity) | Surrogate key. |
| category_id | NUMBER(10) | No | FK fk_service_category → SERVICE_CATEGORY; nn_service_category_id | Links the service to its dataset category. |
| service_name | VARCHAR2(60) | No | nn_service_service_name; UQ uq_service_service_name | Name shown to the receptionist; unique so the price list has no duplicates. |
| price | NUMBER(10,2) | No | nn_service_price; CK ck_service_price (> 0) | Current price in the dataset's money units. A price of 0 or less would be a data error. |
| duration_min | NUMBER(3) | No | nn_service_duration_min; CK ck_service_duration_min (5 to 480) | Minutes the service takes; used later to detect overlapping bookings. |

## BOOKING
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| booking_id | NUMBER(10) | No | PK pk_booking (identity) | Surrogate key; for dataset rows it equals the raw row index (0 to 1,951). |
| client_id | NUMBER(10) | No | FK fk_booking_client → CLIENT; nn_booking_client_id | Who booked. Required: every booking has a client. |
| stylist_id | NUMBER(10) | No | FK fk_booking_stylist → STYLIST; nn_booking_stylist_id | Who performs the service. |
| visit_id | NUMBER(10) | Yes | FK fk_booking_previous_visit → PREVIOUS_VISIT; UQ uq_booking_visit_id | The client's previous visit, if any. Nullable (first-time clients). |
| booking_date | DATE | No | nn_booking_booking_date | Calendar date of the appointment (generated; falls on the real weekday). |
| start_time | VARCHAR2(5) | No | nn_booking_start_time; CK ck_booking_start_time (HH24:MI) | Start time as text 'HH:MI'. The dataset's time-of-day band is used to choose it. |
| status | VARCHAR2(10) | No | DEFAULT 'BOOKED'; nn_booking_status; CK ck_booking_status (BOOKED, COMPLETED, CANCELLED, NO_SHOW) | Where the appointment is in its life. Replaces the dataset's no-show flag (no-show = status NO_SHOW). |
| recency_days | NUMBER(4) | Yes | CK ck_booking_recency_days (> 0) | Days since the previous visit; NULL for first-time clients (the file used 0 as a placeholder). |
| created_on | DATE | No | DEFAULT SYSDATE; nn_booking_created_on | When the row was inserted. |

## BOOKING_SERVICE
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| booking_id | NUMBER(10) | No | PK (part) pk_booking_service; FK fk_booking_service_booking → BOOKING | The booking. |
| service_id | NUMBER(10) | No | PK (part) pk_booking_service; FK fk_booking_service_service → SERVICE | The service; the pair is unique, so a service is not listed twice in one booking. |
| unit_price | NUMBER(10,2) | No | nn_booking_service_unit_price; CK ck_booking_service_unit_price (> 0) | Price charged at booking time, so old totals do not change when the price list changes. |

## PAYMENT
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| payment_id | NUMBER(10) | No | PK pk_payment (identity) | Surrogate key. |
| booking_id | NUMBER(10) | No | FK fk_payment_booking → BOOKING; nn_payment_booking_id | What the money is for. |
| amount | NUMBER(10,2) | No | nn_payment_amount; CK ck_payment_amount (> 0) | Amount in the dataset's money units. |
| method | VARCHAR2(15) | No | nn_payment_method; CK ck_payment_method (CASH, MOBILE_MONEY, CARD) | How the client paid. |
| paid_on | DATE | No | DEFAULT SYSDATE; nn_payment_paid_on | When the money was received. |

## PREVIOUS_VISIT
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| visit_id | NUMBER(10) | No | PK pk_previous_visit (identity) | Surrogate key, 1 to 1,003 in file order. |
| category_id | NUMBER(10) | No | FK fk_previous_visit_category → SERVICE_CATEGORY; nn_previous_visit_category_id | Category of that earlier visit. |
| stylist_id | NUMBER(10) | No | FK fk_previous_visit_stylist → STYLIST; nn_previous_visit_stylist_id | Who served the client then. |
| services_count | NUMBER(2) | No | DEFAULT 0; nn_previous_visit_services_count; CK ck_previous_visit_services_count (0 to 10) | Services that day (data: 0 to 3). |
| receipt_total | NUMBER(8,2) | Yes | CK ck_previous_visit_receipt_total (≥ 0) | Amount paid then, in the dataset's units. NULL when missing. |
| day_of_week | VARCHAR2(10) | No | nn_previous_visit_day_of_week; CK ck_previous_visit_day_of_week (Monday to Sunday) | Weekday of the earlier visit (the file has no date). |
| time_of_day | VARCHAR2(10) | Yes | CK ck_previous_visit_time_of_day (morning, afternoon, evening) | Unknown for 145 visits, so NULL is allowed. |
| noshow_flag | NUMBER(1) | No | DEFAULT 0; nn_previous_visit_noshow_flag; CK ck_previous_visit_noshow_flag (0, 1) | Was that earlier booking a no-show. |
| product_flag | NUMBER(1) | No | DEFAULT 0; nn_previous_visit_product_flag; CK ck_previous_visit_product_flag (0, 1) | Did the client buy a product. |

## CLIENT_HISTORY
| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| history_id | NUMBER(10) | No | PK pk_client_history (identity) | Surrogate key (= booking row index + 1). |
| booking_id | NUMBER(10) | No | FK fk_client_history_booking → BOOKING (ON DELETE CASCADE); UQ uq_client_history_booking_id | The booking this snapshot belongs to; one snapshot per booking. |
| total_revenue | NUMBER(10,2) | No | DEFAULT 0; CK ck_client_history_total_revenue (≥ 0) | Money paid by the client so far (dataset units). |
| total_bookings | NUMBER(4) | No | DEFAULT 0; CK ck_client_history_total_bookings (≥ 0) | Bookings so far. |
| total_style | NUMBER(4) | No | DEFAULT 0; CK ck_client_history_total_style (≥ 0) | Style services so far. |
| total_color | NUMBER(4) | No | DEFAULT 0; CK ck_client_history_total_color (≥ 0) | Color services so far. |
| total_product | NUMBER(4) | No | DEFAULT 0; CK ck_client_history_total_product (≥ 0) | Product purchases so far. |
| total_cancellations | NUMBER(4) | No | DEFAULT 0; CK ck_client_history_total_cancellations (≥ 0) | Cancellations so far. |
| total_noshows | NUMBER(4) | No | DEFAULT 0; CK ck_client_history_total_noshows (≥ 0) | No-shows so far. |
| (table rule) | | | CK ck_client_history_service_mix: total_bookings ≥ total_style + total_color | Style + color services cannot exceed all bookings (the rest are MISC). 0 violations in the data. |

Rules that a CHECK cannot express (they need other tables) are written in Phase V and VI as procedures and triggers: no payment for a cancelled booking, no overlapping bookings for one stylist, payment total not above the booking total.

## Foreign-key decision table
| Foreign key name | Child table | Parent table | Rule chosen | Why this rule |
|---|---|---|---|---|
| fk_booking_client | BOOKING | CLIENT | NO ACTION | Sales history must never be lost: a client with bookings cannot be deleted. |
| fk_booking_stylist | BOOKING | STYLIST | NO ACTION | A stylist with bookings cannot be deleted; set the stylist INACTIVE instead. |
| fk_booking_previous_visit | BOOKING | PREVIOUS_VISIT | ON DELETE SET NULL | The booking is the main record; if its previous-visit detail is removed, the booking stays and `visit_id` becomes NULL. |
| fk_booking_service_booking | BOOKING_SERVICE | BOOKING | ON DELETE CASCADE | A service line cannot exist without its booking. |
| fk_booking_service_service | BOOKING_SERVICE | SERVICE | NO ACTION | A service that was sold cannot be deleted (it would change old bookings); retire it instead. |
| fk_payment_booking | PAYMENT | BOOKING | NO ACTION | Payments are financial records: a booking that has payments cannot be deleted. |
| fk_service_category | SERVICE | SERVICE_CATEGORY | NO ACTION | A category that has services cannot disappear. |
| fk_previous_visit_stylist | PREVIOUS_VISIT | STYLIST | NO ACTION | Past visits keep their stylist. |
| fk_previous_visit_category | PREVIOUS_VISIT | SERVICE_CATEGORY | NO ACTION | Past visits keep their category. |
| fk_client_history_booking | CLIENT_HISTORY | BOOKING | ON DELETE CASCADE | A history snapshot has no meaning without its booking. |

## Referential actions in Oracle (complete the last two columns in your own words)
| Rule | Oracle support | What happens to the child rows when the parent changes | When and why to apply it |
|---|---|---|---|
| ON DELETE CASCADE | Supported | [write in your own words] | [write in your own words] |
| ON DELETE SET NULL | Supported (FK column must be nullable) | [write in your own words] | [write in your own words] |
| NO ACTION / RESTRICT | NO ACTION is Oracle's default (no clause written). The RESTRICT keyword is not supported in Oracle; it exists in MySQL and PostgreSQL. | [write in your own words] | [write in your own words] |
| ON UPDATE CASCADE | Not supported in Oracle (available in MySQL, PostgreSQL, SQL Server) | [write in your own words] | [write in your own words] |

### Key updates without ON UPDATE CASCADE (3 to 5 lines, your own words)
[write in your own words how you would handle a change of a primary key value in Oracle]
(Hint for yourself: every key here is a surrogate identity number that never changes, so updates are not needed. Think about what you would do for a natural key.)

## Indexes (reason for each)
| Index | Columns | Reason |
|---|---|---|
| pk_* | primary keys | Created by the PK constraints (incl. the composite key of BOOKING_SERVICE, which also serves its booking_id FK). |
| uq_client_phone, uq_client_email, uq_stylist_stylist_code, uq_service_category_category_name, uq_service_service_name | unique columns | Created by UNIQUE; also speed up look-ups, e.g. finding a client by phone at the reception. |
| uq_booking_visit_id | booking.visit_id | Also the index for FK `fk_booking_previous_visit`. |
| uq_client_history_booking_id | client_history.booking_id | Also the index for FK `fk_client_history_booking` (the cascade uses it). |
| idx_booking_client_id | booking.client_id | FK index; a client's bookings. |
| idx_booking_stylist_id | booking.stylist_id | FK index; a stylist's bookings. |
| idx_booking_service_service_id | booking_service.service_id | FK index (the booking_id side is covered by the composite PK). |
| idx_payment_booking_id | payment.booking_id | FK index; payments of a booking. |
| idx_service_category_id | service.category_id | FK index. |
| idx_previous_visit_stylist_id, idx_previous_visit_category_id | previous_visit FKs | FK indexes. |
| idx_booking_stylist_date | booking(stylist_id, booking_date, start_time) | Composite: the double-booking check and the stylist's day schedule filter by stylist, date and time (execution plan compared before/after). |
| idx_client_upper_last_name | client(UPPER(last_name)) | Function-based: case-insensitive search by surname. |

All indexes are stored in `salonease_idx`; all tables in `salonease_data`.

## Views
| View | Type | Purpose |
|---|---|---|
| vw_booking_details | Reporting, WITH READ ONLY | One readable row per booking: client, stylist, services total, status. |
| vw_daily_revenue | GROUP BY | Payments received and number of bookings per day (the owner's daily and monthly revenue). |
| vw_service_popularity | GROUP BY | How often each service is booked and the revenue it brings (popular services). |
| vw_noshow_bookings | WITH CHECK OPTION | Only NO_SHOW bookings; the check option stops changes through the view that would move a row out of it. |
