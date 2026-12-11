# Dataset card: Hair Salon No-Show Dataset

## 1. Source

| Item | Detail |
|---|---|
| Name | Hair Salon No-Show Dataset (wrangled version) |
| Author / platform | frederickferguson, Kaggle |
| Link | https://www.kaggle.com/datasets/frederickferguson/hair-salon-no-show-data-set? |
| Licence | CC0: Public Domain |
| Format | CSV, comma separated, one header row |
| File | `data/raw/hair_salon_no_show_wrangled_df.csv` (kept exactly as downloaded, never edited) |
| Size | 1,952 records, 22 columns (the first column is an unnamed row index), 150,022 bytes |
| Origin | A hair salon in Toronto, March to July 2018, shared with the owner's permission, according to the dataset description |

## 2. What one record represents

One row is **one booking** at the salon. It holds the booking's day, time of day, service category and stylist; whether the client did not show up (`noshow`); and, for returning clients, details of the client's **previous visit** and the client's running totals up to that booking. The file has no client ID and no calendar dates, so rows cannot be linked to each other.

## 3. Personal data

- No client names, phone numbers, emails, ID numbers or dates of birth.
- Stylist **first names** appear in `book_staff` and `last_staff` (plus the value HOUSE, which is not a person). They are public in the original Kaggle file. The raw file stays untouched; in the database and in all design documents stylists are replaced by codes S1 to S6 (HOUSE stays HOUSE).

## 4. Data quality report (counts only; nothing is fixed in Phase II)

| # | Check | Count | Share of 1,952 rows |
|---|---|---|---|
| 1 | `book_tod` (booking time of day) blank | 235 | 12.0% |
| 2 | `last_category`, `last_staff`, `last_dow` blank (no previous visit) | 949 each | 48.6% |
| 3 | `last_tod` blank | 1094 (949 no previous visit + 145 previous visits with unknown time) | 56.0% |
| 4 | Rows identical in all 21 columns except the index | 767 extra rows in 112 groups (879 rows involved, 867 of them first-time bookings) | 39.3% |
| 5 | `recency` = 0 used to mean "no previous visit" (a placeholder, not a real number of days) | 949 | 48.6% |
| 6 | `last_receipt_tot` = 0 | 1201 (949 no previous visit + 140 previous visits with services but no amount + 112 with no services) | 61.5% |
| 7 | `last_day_services` = 0 | 1061 (949 no previous visit + 112 previous visits with no services) | 54.4% |
| 8 | Previous visits flagged as no-show (`last_noshow` = 1) | 149 | 7.6% |
| 9 | Receipt amounts with decimals (for example 206.5) | 73 | 3.7% |
| 10 | `last_cumbook` larger than `last_cumstyle` + `last_cumcolor` (the difference is MISC services, which have no column) | 92 | 4.7% |
| 11 | Booked stylist is HOUSE (not a person) | 20 booked, 16 as previous stylist | 1.0% |
| 12 | Bookings on Monday / Sunday (very few) | 1 / 54 | 0.1% / 2.8% |
| 13 | Mixed text conventions: stylists and categories in UPPER CASE, time of day in lower case, weekdays capitalised | 3 conventions in 4 text column groups | n/a |
| 14 | Columns with no calendar date or client ID | 2 missing keys (date, client) | n/a |
| 15 | Leading or trailing spaces, non-numeric text in number columns | 0 | 0.0% |

Other facts: 224 of 1,952 bookings are no-shows (11.5%); 1003 rows have a previous visit and 949 are first-time bookings.

## 5. What this means for the next phases

- Blanks and placeholder zeros (items 1 to 7) become NULL in Phase IV, and `recency` becomes NULL for first-time bookings.
- The identical rows in item 4 are almost all first-time bookings with all-zero history. With no ID or date they cannot be told apart, so they are kept as separate bookings.
- Text values (item 13) are standardised in Phase IV.
