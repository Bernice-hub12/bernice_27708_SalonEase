# Normalization: from the raw CSV to Third Normal Form

Raw file: `data/raw/hair_salon_no_show_wrangled_df.csv`, 1,952 rows. In every table below, stylist first names are shown as codes (S1 to S6, HOUSE) because the raw file holds staff names. Sample rows are real rows, identified by their row index in the raw file.

## 0. What the data can and cannot tell us

The file has **no client ID, no appointment ID and no calendar date**. So the only key available is the row index (one row = one booking), and clients cannot be followed from row to row. The design below respects this.

Functional dependency tests on the real data (a dependency A → B holds only if every value of A has exactly one value of B):

| Test | Question | Values of A with more than one B | Result |
|---|---|---|---|
| book_staff → book_category | Does the stylist decide the service category? | 7 of 7 | No: not a dependency |
| last_staff → last_category | Does the previous stylist decide the previous category? | 6 of 8 | No: not a dependency |
| book_dow → book_tod | Does the weekday decide the time of day? | 6 of 7 | No: not a dependency |
| last_dow → last_tod | Does the previous weekday decide the previous time of day? | 6 of 8 | No: not a dependency |
| last_cumbook → last_cumrev | Do total bookings decide total revenue? | 19 of 21 | No: not a dependency |
| last_category, last_day_services → last_receipt_tot | Do category and number of services decide the amount paid? | 6 of 12 | No: not a dependency |

What these tests mean:
- A stylist does **not** decide the service category (every stylist does several categories), so I do **not** split on that. Dropping this split is a decision based on the data.
- A weekday does not decide the time of day, and total bookings do not decide total revenue, so those columns also stay where they are.
- The splits I do make come from what each group of columns **describes**, explained in the steps below.

## 1. UNF (unnormalised form)

One raw record holds three different things side by side: the booking, the client's **previous visit**, and the client's **running totals**. The same four facts (category, stylist, weekday, time of day) are written twice, once for the booking (`book_*`) and once for the previous visit (`last_*`): this is a **repeating group of columns**. Key: the row index.

Real rows (row index shown), part A: the booking.

| row | book_tod | book_dow | book_category | book_staff | noshow | recency |
|---|---|---|---|---|---|---|
| 0 | afternoon | Wednesday | STYLE | S1 | 0 | 0 |
| 2 | (blank) | Wednesday | STYLE | S1 | 0 | 35 |
| 4 | evening | Saturday | STYLE | S3 | 0 | 9 |
| 5 | afternoon | Saturday | STYLE | S3 | 0 | 14 |
| 10 | (blank) | Saturday | STYLE | S3 | 1 | 15 |

Part B: the previous visit (blank = no previous visit).

| row | last_category | last_staff | last_day_services | last_receipt_tot | last_dow | last_tod | last_noshow | last_prod_flag |
|---|---|---|---|---|---|---|---|---|
| 0 | (blank) | (blank) | 0 | 0 | (blank) | (blank) | 0 | 0 |
| 2 | COLOR | S2 | 2 | 262 | Wednesday | morning | 0 | 1 |
| 4 | STYLE | S3 | 1 | 35 | Thursday | afternoon | 0 | 0 |
| 5 | STYLE | S3 | 1 | 55 | Saturday | evening | 0 | 0 |
| 10 | STYLE | S4 | 1 | 100.4 | Friday | afternoon | 0 | 1 |

Part C: the client's running totals.

| row | last_cumrev | last_cumbook | last_cumstyle | last_cumcolor | last_cumprod | last_cumcancel | last_cumnoshow |
|---|---|---|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 2 | 262 | 2 | 1 | 1 | 2 | 0 | 0 |
| 4 | 35 | 1 | 1 | 0 | 0 | 0 | 0 |
| 5 | 90 | 2 | 2 | 0 | 0 | 0 | 0 |
| 10 | 80 | 2 | 2 | 0 | 2 | 0 | 0 |

## 2. 1NF (first normal form)

**Dependency removed: repeating group.** The previous visit repeats the booking's own fields (category, stylist, weekday, time of day). I move it to its own table, one row per previous visit, linked to the booking by `booking_id`. Every cell holds a single value and each table has a key.

A first-time booking (row 0) has no previous visit, so it gets **no row** in PREVIOUS_VISIT: this removes 949 rows of blank cells from the old layout.

BOOKING_1NF (key: booking_id):

| booking_id | book_tod | book_dow | book_category | book_staff | noshow | recency | cumrev | cumbook | cumstyle | cumcolor | cumprod | cumcancel | cumnoshow |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | afternoon | Wednesday | STYLE | S1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 2 | (blank) | Wednesday | STYLE | S1 | 0 | 35 | 262 | 2 | 1 | 1 | 2 | 0 | 0 |
| 4 | evening | Saturday | STYLE | S3 | 0 | 9 | 35 | 1 | 1 | 0 | 0 | 0 | 0 |
| 5 | afternoon | Saturday | STYLE | S3 | 0 | 14 | 90 | 2 | 2 | 0 | 0 | 0 | 0 |
| 10 | (blank) | Saturday | STYLE | S3 | 1 | 15 | 80 | 2 | 2 | 0 | 2 | 0 | 0 |

PREVIOUS_VISIT_1NF (key: booking_id; only bookings that have a previous visit):

| booking_id | last_category | last_staff | last_day_services | last_receipt_tot | last_dow | last_tod | last_noshow | last_prod_flag |
|---|---|---|---|---|---|---|---|---|
| 2 | COLOR | S2 | 2 | 262 | Wednesday | morning | 0 | 1 |
| 4 | STYLE | S3 | 1 | 35 | Thursday | afternoon | 0 | 0 |
| 5 | STYLE | S3 | 1 | 55 | Saturday | evening | 0 | 0 |
| 10 | STYLE | S4 | 1 | 100.4 | Friday | afternoon | 0 | 1 |

## 3. 2NF (second normal form)

**Dependency removed: none needed (no partial dependency).** A partial dependency can only exist when the key has two or more columns. Both tables have a single-column key (`booking_id`), so every column already depends on the whole key and 2NF is met without splitting. The rows are the same as in 1NF.

## 4. 3NF (third normal form)

Three transitive dependencies are removed (a column that depends on something other than the key):

1. **Client totals → CLIENT_HISTORY.** `cumrev` to `cumnoshow` describe the client's account up to that booking, not the booking itself: booking_id → history → totals. They move to CLIENT_HISTORY (one row per booking, because there is no client ID to share rows).
2. **Stylist → STYLIST.** The stylist code is repeated across thousands of rows and in two tables (booked stylist, previous stylist). booking_id → stylist → stylist code. One STYLIST row per stylist means a change is made in one place, and a stylist can later get phone, schedule and so on.
3. **Service category → SERVICE_CATEGORY.** Same reason: booking_id → category → category name, used by BOOKING and PREVIOUS_VISIT. Later it can carry prices.

Be honest about the strength of each split: stylist and category have no other columns in this file yet, so splits 2 and 3 are for consistency (one spelling per stylist, one place to change it, foreign keys that stop typos) and for the attributes SalonEase adds later. The strongest split is CLIENT_HISTORY.

The five 3NF tables, with real rows from the same bookings.

STYLIST (all 7 rows):

| stylist_id (PK) | stylist_code |
|---|---|
| 1 | S1 |
| 2 | S2 |
| 3 | S3 |
| 4 | S4 |
| 5 | S5 |
| 6 | S6 |
| 7 | HOUSE |

SERVICE_CATEGORY (all 3 rows):

| category_id (PK) | category_name |
|---|---|
| 1 | COLOR |
| 2 | MISC |
| 3 | STYLE |

CLIENT_HISTORY (history_id = row index + 1):

| history_id (PK) | total_revenue | total_bookings | total_style | total_color | total_product | total_cancellations | total_noshows |
|---|---|---|---|---|---|---|---|
| 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 3 | 262 | 2 | 1 | 1 | 2 | 0 | 0 |
| 5 | 35 | 1 | 1 | 0 | 0 | 0 | 0 |
| 6 | 90 | 2 | 2 | 0 | 0 | 0 | 0 |
| 11 | 80 | 2 | 2 | 0 | 2 | 0 | 0 |

PREVIOUS_VISIT (visit_id counts previous visits in file order; bookings 2, 4, 5 and 10 have one):

| visit_id (PK) | category_id (FK) | stylist_id (FK) | services_count | receipt_total | day_of_week | time_of_day | noshow_flag | product_flag |
|---|---|---|---|---|---|---|---|---|
| 1 | 1 | 2 | 2 | 262 | Wednesday | morning | 0 | 1 |
| 2 | 3 | 3 | 1 | 35 | Thursday | afternoon | 0 | 0 |
| 3 | 3 | 3 | 1 | 55 | Saturday | evening | 0 | 0 |
| 7 | 3 | 4 | 1 | 100.4 | Friday | afternoon | 0 | 1 |

BOOKING (booking 0 has no previous visit, so visit_id is blank = NULL):

| booking_id (PK) | stylist_id (FK) | category_id (FK) | booked_day | booked_time | noshow_flag | recency_days | visit_id (FK) | history_id (FK) |
|---|---|---|---|---|---|---|---|---|
| 0 | 1 | 3 | Wednesday | afternoon | 0 | (blank) | (blank) | 1 |
| 2 | 1 | 3 | Wednesday | (blank) | 0 | 35 | 1 | 3 |
| 4 | 3 | 3 | Saturday | evening | 0 | 9 | 2 | 5 |
| 5 | 3 | 3 | Saturday | afternoon | 0 | 14 | 3 | 6 |
| 10 | 3 | 3 | Saturday | (blank) | 1 | 15 | 7 | 11 |

Every non-key column in each table now depends on the key, the whole key and nothing but the key. See `erd.png` for the relationships and `data_dictionary.md` for every column.

Limits of this design (be ready to say these in class): because the file has no client ID, CLIENT_HISTORY is a snapshot per booking, not a real client table. A real CLIENT table can be added in later phases when SalonEase data is created.

## 5. Field mapping and cleaning checklist (all 22 raw columns)

| Raw column | Target table.column | Conversion and cleaning to do in Phase IV |
|---|---|---|
| (unnamed index) | BOOKING.booking_id | Used as the booking key as it is. Number. |
| book_tod | BOOKING.booked_time | Text. Blank → NULL (235 rows). Lower-case words kept. |
| book_dow | BOOKING.booked_day | Text weekday. Standardise spelling and case. |
| book_category | BOOKING.category_id | Text → number: look up in SERVICE_CATEGORY (COLOR, MISC, STYLE). |
| book_staff | BOOKING.stylist_id | Text → number: look up in STYLIST. First names replaced by codes S1 to S6 and HOUSE. |
| last_category | PREVIOUS_VISIT.category_id | Text → number via SERVICE_CATEGORY. Blank means no previous visit, so no PREVIOUS_VISIT row (949 rows). |
| last_staff | PREVIOUS_VISIT.stylist_id | Text → number via STYLIST (codes). Blank → no PREVIOUS_VISIT row. |
| last_day_services | PREVIOUS_VISIT.services_count | Number. 0 is kept (previous visit with no services, 112 rows). |
| last_receipt_tot | PREVIOUS_VISIT.receipt_total | Text → number with decimals (73 rows have decimals). 0 kept for previous visits. |
| last_dow | PREVIOUS_VISIT.day_of_week | Text weekday. Blank → no PREVIOUS_VISIT row. |
| last_tod | PREVIOUS_VISIT.time_of_day | Text. Blank → NULL (145 previous visits with unknown time). |
| last_noshow | PREVIOUS_VISIT.noshow_flag | 0/1 text → number flag (0 or 1). |
| last_prod_flag | PREVIOUS_VISIT.product_flag | 0/1 text → number flag (0 or 1). |
| last_cumrev | CLIENT_HISTORY.total_revenue | Text → number with decimals. |
| last_cumbook | CLIENT_HISTORY.total_bookings | Number (whole). |
| last_cumstyle | CLIENT_HISTORY.total_style | Number (whole). |
| last_cumcolor | CLIENT_HISTORY.total_color | Number (whole). |
| last_cumprod | CLIENT_HISTORY.total_product | Number (whole). |
| last_cumcancel | CLIENT_HISTORY.total_cancellations | Number (whole). |
| last_cumnoshow | CLIENT_HISTORY.total_noshows | Number (whole). |
| noshow | BOOKING.noshow_flag | 0/1 text → number flag. This is the outcome to analyse. |
| recency | BOOKING.recency_days | Number of days. 0 means "no previous visit" (949 rows) → NULL. |

No raw column is dropped. Row 2 in the raw file shows the idea: the blank `book_tod` becomes NULL, while the previous-visit columns fill PREVIOUS_VISIT.

## 6. Walk-through for the class demo: one record from raw file to 3NF tables

Take raw row **5**. Each value ends up here:

| Raw column | Raw value | Where it goes |
|---|---|---|
| booking_id (row index) | 5 | BOOKING.booking_id |
| book_tod | afternoon | BOOKING.booked_time |
| book_dow | Saturday | BOOKING.booked_day |
| book_category | STYLE | BOOKING.category_id = 3 (SERVICE_CATEGORY row STYLE) |
| book_staff | S3 (name replaced) | BOOKING.stylist_id = 3 (STYLIST row S3) |
| last_category | STYLE | PREVIOUS_VISIT.category_id = 3 |
| last_staff | S3 | PREVIOUS_VISIT.stylist_id = 3 |
| last_day_services / last_receipt_tot | 1 / 55 | PREVIOUS_VISIT.services_count / receipt_total |
| last_dow / last_tod | Saturday / evening | PREVIOUS_VISIT.day_of_week / time_of_day |
| last_noshow / last_prod_flag | 0 / 0 | PREVIOUS_VISIT.noshow_flag / product_flag |
| last_cumrev … last_cumnoshow | 90, 2, 2, 0, 0, 0, 0 | CLIENT_HISTORY row 6 |
| noshow | 0 | BOOKING.noshow_flag |
| recency | 14 | BOOKING.recency_days |

In 5 minutes: open the raw file, point to row 5, then show the BOOKING row with booking_id 5, its PREVIOUS_VISIT row (visit_id 3), its CLIENT_HISTORY row (history_id 6), and the STYLIST and SERVICE_CATEGORY rows its foreign keys point to. Practise saying why a stylist did not become a dependency of the category (the dependency test in section 0).
