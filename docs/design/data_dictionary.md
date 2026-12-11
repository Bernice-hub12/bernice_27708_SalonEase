# Data dictionary (logical design)

Notation: PK = primary key, FK = foreign key, Required = must have a value, Unique = no two rows may share the value. Data types and sizes are added in Phase IV.

## STYLIST
A stylist (or the house) who performs services. Stylists appear as codes.

| Column | Meaning | Key | Required | Unique |
|---|---|---|---|---|
| stylist_id | Identifier of the stylist | PK | Yes | Yes |
| stylist_code | Anonymised code: S1 to S6 for staff, HOUSE for the house | (blank) | Yes | Yes |

## SERVICE_CATEGORY
A group of services.

| Column | Meaning | Key | Required | Unique |
|---|---|---|---|---|
| category_id | Identifier of the category | PK | Yes | Yes |
| category_name | STYLE, COLOR or MISC | (blank) | Yes | Yes |

## CLIENT_HISTORY
The client's running totals up to a booking (one row per booking, since the file has no client ID).

| Column | Meaning | Key | Required | Unique |
|---|---|---|---|---|
| history_id | Identifier of the snapshot | PK | Yes | Yes |
| total_revenue | Total money paid by the client so far | (blank) | Yes | No |
| total_bookings | Total bookings by the client so far | (blank) | Yes | No |
| total_style | Total style services so far | (blank) | Yes | No |
| total_color | Total color services so far | (blank) | Yes | No |
| total_product | Total product purchases so far | (blank) | Yes | No |
| total_cancellations | Total cancellations so far | (blank) | Yes | No |
| total_noshows | Total no-shows so far | (blank) | Yes | No |

## PREVIOUS_VISIT
A client's previous visit before a booking. Only exists for returning clients.

| Column | Meaning | Key | Required | Unique |
|---|---|---|---|---|
| visit_id | Identifier of the previous visit | PK | Yes | Yes |
| category_id | Service category of that visit | FK → SERVICE_CATEGORY | Yes | No |
| stylist_id | Stylist at that visit | FK → STYLIST | Yes | No |
| services_count | Number of services on that day | (blank) | Yes | No |
| receipt_total | Amount paid at that visit | (blank) | Yes | No |
| day_of_week | Weekday of that visit | (blank) | Yes | No |
| time_of_day | Morning, afternoon or evening | (blank) | No (unknown for {Q['lt_prev']} visits) | No |
| noshow_flag | 1 if that visit was a no-show, else 0 | (blank) | Yes | No |
| product_flag | 1 if the client bought a product, else 0 | (blank) | Yes | No |

## BOOKING
One booking at the salon.

| Column | Meaning | Key | Required | Unique |
|---|---|---|---|---|
| booking_id | Identifier of the booking (the raw row index) | PK | Yes | Yes |
| stylist_id | Stylist booked | FK → STYLIST | Yes | No |
| category_id | Service category booked | FK → SERVICE_CATEGORY | Yes | No |
| booked_day | Weekday of the booking | (blank) | Yes | No |
| booked_time | Morning, afternoon or evening | (blank) | No (unknown for {Q['tod_blank']} bookings) | No |
| noshow_flag | 1 if the client did not show up, else 0 | (blank) | Yes | No |
| recency_days | Days since the client's previous visit | (blank) | No (empty for first-time bookings) | No |
| visit_id | The client's previous visit, if any | FK → PREVIOUS_VISIT | No (first-time bookings have none) | Yes (a previous visit belongs to one booking) |
| history_id | The client's running totals at this booking | FK → CLIENT_HISTORY | Yes | Yes (one snapshot per booking) |

## Relationships and cardinality

| Relationship | Cardinality | Optionality |
|---|---|---|
| STYLIST – BOOKING | One stylist, many bookings | A booking must have a stylist; a stylist may have no bookings |
| SERVICE_CATEGORY – BOOKING | One category, many bookings | A booking must have a category; a category may have no bookings |
| STYLIST – PREVIOUS_VISIT | One stylist, many previous visits | A previous visit must have a stylist |
| SERVICE_CATEGORY – PREVIOUS_VISIT | One category, many previous visits | A previous visit must have a category |
| PREVIOUS_VISIT – BOOKING | One to one | A booking may have no previous visit; a previous visit belongs to exactly one booking |
| CLIENT_HISTORY – BOOKING | One to one | A booking has exactly one history row, and each history row belongs to one booking |
