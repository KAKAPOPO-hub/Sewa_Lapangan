# Booking API

All endpoints are mounted under `/api`. Booking creation and User endpoints
require a Bearer JWT with the `user` role. Owner booking queries require the
`owner` role and are scoped to Venues owned by that JWT.

| Method | Path | Purpose |
| --- | --- | --- |
| POST | `/bookings` | Create a pending Booking |
| GET | `/bookings/me` | List the authenticated User's Bookings |
| PATCH | `/bookings/:id/cancel` | Cancel an owned pending Booking |
| GET | `/owner/bookings` | List Bookings for the authenticated Owner's Venue |

Create a Booking with JSON fields `court_id`, `booking_date` (`YYYY-MM-DD`),
`start_hour` (0-23), and `duration_hours` (1-24). Slots use whole hours.
`user_id`, `total_price`, and `status` are server-controlled; extra fields are
rejected. The server calculates `total_price` from the Court's hourly price
and creates the Booking with `pending` status.

Only active Courts can be booked. Booking must fit within the Venue's
`openHour`/`closeHour`. Pending and paid Bookings block overlapping slots;
cancelled Bookings do not. Legacy Bookings with `court_id` set to `NULL` block
overlapping slots Venue-wide. A pending Booking can be cancelled by its User;
paid and already-cancelled Bookings cannot be cancelled through this endpoint.
Cancellation changes status and does not physically delete the Booking.

The booking date's past-date check uses the backend process's local calendar
date. Configure the backend timezone to the Venue's business timezone.
