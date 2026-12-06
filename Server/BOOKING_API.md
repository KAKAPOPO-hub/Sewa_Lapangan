# Booking API

All endpoints are mounted under `/api`. Booking creation and User endpoints
require a Bearer JWT with the `user` role. Owner booking queries require the
`owner` role and are scoped to Venues owned by that JWT.

## Database setup

Before starting the backend with the payment endpoints, apply the database
migrations from the `Server` directory:

```powershell
npm run db:migrate
```

This requires `DATABASE_URL` to point to the intended PostgreSQL database.
Migration `0004_manual_payments` creates the payment table and payment enums.

| Method | Path | Purpose |
| --- | --- | --- |
| POST | `/bookings` | Create a pending Booking and Payment atomically |
| GET | `/bookings/me` | List the authenticated User's Bookings |
| PATCH | `/bookings/:id/cancel` | Cancel an owned pending Booking |
| GET | `/owner/bookings` | List Bookings for the authenticated Owner's Venue |
| GET | `/payments/me` | List the authenticated User's Payments |
| GET | `/payments/me/:id` | Get an owned Payment invoice |
| POST | `/payments/:id/request-verification` | Request manual Owner verification without an image |
| POST | `/payments/:id/proof` | Upload or replace proof image (`image` field) |
| GET | `/owner/payments/pending` | List proof uploads awaiting Owner review |
| GET | `/owner/payments/:id` | Get a Payment owned by the authenticated Owner |
| PATCH | `/owner/payments/:id/review` | Accept or reject a proof upload |

Create a Booking with JSON fields `court_id`, `booking_date` (`YYYY-MM-DD`),
`start_hour` (0-23), `duration_hours` (1-24), and `payment_method`
(`bank_transfer`, `e_wallet`, or `qris`). Slots use whole hours. `user_id`,
`total_price`, Booking `status`, Payment `amount`, Payment `status`, and
`transaction_number` are server-controlled; extra fields are rejected. The
server creates a pending Booking and its one-to-one pending Payment in one
database transaction. Payment amount is copied from the server-calculated
Booking total.

Only active Courts can be booked. Booking must fit within the Venue's
`openHour`/`closeHour`. Pending and paid Bookings block overlapping slots;
cancelled Bookings do not. Legacy Bookings with `court_id` set to `NULL` block
overlapping slots Venue-wide. A pending Booking can be cancelled by its User;
paid and already-cancelled Bookings cannot be cancelled through this endpoint.
Cancellation changes status and does not physically delete the Booking.

The booking date's past-date check uses the backend process's local calendar
date. Configure the backend timezone to the Venue's business timezone.

Payment proof uploads use the existing 5 MB image upload limit and are stored
in Cloudinary. Uploading or replacing proof never marks a payment successful.
An Owner of the Booking's Venue must review it. Accepting changes Payment to
`success` and Booking to `paid` atomically. Rejecting changes Payment to
`failed`, records a reason, and leaves Booking `pending`; the User can upload
replacement proof for that Payment.

Users who cannot upload an image can request manual verification from their
invoice. The request remains pending until the Venue's Owner checks the
payment and accepts or rejects it. A request does not mark Payment successful.

Pending Bookings without proof expire after 15 minutes using the backend and
database clock. Expiration is applied transactionally on Booking, Availability,
and Payment endpoints; the Booking becomes `cancelled` and its Payment becomes
`failed`. A Booking with proof is not expired while awaiting Owner review.
Cancelled Bookings no longer block Availability. Availability continues to
use Venue `openHour`/`closeHour`, date-specific Court conflicts, legacy
venue-wide conflicts, and the existing Venue/Court locks for booking creation.

Payment destination information is returned on the invoice from these optional
backend environment variables:

- Bank transfer: `COURT_BANK_NAME`, `COURT_BANK_ACCOUNT_NAME`,
  `COURT_BANK_ACCOUNT_NUMBER`
- E-Wallet: `COURT_EWALLET_PROVIDER`, `COURT_EWALLET_ACCOUNT_NAME`,
  `COURT_EWALLET_ACCOUNT_NUMBER`
- QRIS: `COURT_QRIS_IMAGE_URL`

Owner review accepts `{"decision":"accept"}` or
`{"decision":"reject","reason":"..."}`. Only a pending Payment with uploaded
proof and a pending Booking can be reviewed; repeated reviews are rejected.
