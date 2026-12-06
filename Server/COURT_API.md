# Court and schedule API

All endpoints are mounted under `/api`. Owner mutations require a Bearer JWT
with the `owner` role, and the authenticated owner must own the Court's Venue.

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/venues/:venueId/courts` | List Courts in a Venue |
| POST | `/venues/:venueId/courts` | Create a Court |
| GET | `/courts/:id` | Get Court detail |
| PATCH | `/courts/:id` | Update a Court |
| DELETE | `/courts/:id` | Permanently delete a Court |
| GET | `/courts/:courtId/schedules` | List a Court's weekly schedule |
| PUT | `/courts/:courtId/schedules/:dayOfWeek` | Create or replace one day's schedule |
| GET | `/courts/:courtId/availability?date=YYYY-MM-DD&startTime=HH:MM&endTime=HH:MM` | Check Court availability |

Create a Venue without a price; pricing belongs to individual Courts. Create a
Court using `multipart/form-data` with a required image file in the `image`
field and `name`, `sportType`, `pricePerHour`, and optional `description` and
`status` fields. The image is uploaded to Cloudinary under `lapangan/courts`;
its URL is stored in the database's `image_url` column and returned as
`imageUrl` in the API response. Update uses the Court fields partially; image
replacement is not supported. Court status can be `active` or `inactive`.
Deleting a Court removes it and its schedules permanently. Existing bookings
are retained with their `courtId` cleared; the linked Cloudinary image is also
deleted when its public ID can be derived from the stored URL.

`dayOfWeek` uses JavaScript weekday numbering: Sunday `0` through Saturday `6`.
For an open day, send `{"isOpen":true,"openTime":"08:00","closeTime":"22:00"}`.
For a closed day, send `{"isOpen":false}`.

Availability uses the Venue's `openHour` and `closeHour`; Court schedule rows
do not affect availability. The current Venue model has one daily opening range
and does not represent closed weekdays, so that range is applied every day.

The Court schedule GET/PUT routes remain available for compatibility, but are
legacy management endpoints and are not an availability source. Do not remove
them or the `court_schedules` table until existing schedule data and clients
have been reviewed.

The existing Booking table has a nullable `court_id` reference (no duplicate
Booking table). `pending` and `paid` bookings linked to the requested Court
block availability; cancelled bookings do not. Existing bookings with no
`court_id` are treated as conflicts for overlapping times at their Venue, with
`reason: "unassigned_venue_booking_conflict"` and
`bookingConflictScope: "venue_legacy"` in the response. This prevents a false
availability result while clearly identifying legacy bookings whose Court
cannot be determined.
