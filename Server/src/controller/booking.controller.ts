import type { Response } from "express";
import { and, desc, eq, inArray } from "drizzle-orm";
import { db } from "../config/db";
import {
  bookingsTable,
  courtsTable,
  usersTable,
  venuesTable,
} from "../config/schema";
import type { AuthRequest } from "../middleware/auth.middleware";
import { isWithinVenueOperatingHours, getBookingConflicts } from "../utils/time";
import { sendApiError } from "../utils/api-error";
import {
  bookingIdParamSchema,
  cancelBookingBodySchema,
  createBookingSchema,
} from "../validations/booking.validation";

const bookingSelection = {
  id: bookingsTable.id,
  userId: bookingsTable.userId,
  venueId: bookingsTable.venueId,
  courtId: bookingsTable.courtId,
  bookingDate: bookingsTable.bookingDate,
  startHour: bookingsTable.startHour,
  durationHours: bookingsTable.durationHours,
  totalPrice: bookingsTable.totalPrice,
  status: bookingsTable.status,
  paymentProofUrl: bookingsTable.paymentProofUrl,
  createdAt: bookingsTable.createdAt,
  user: {
    id: usersTable.id,
    username: usersTable.username,
  },
  venue: {
    id: venuesTable.id,
    name: venuesTable.name,
    address: venuesTable.address,
  },
  court: {
    id: courtsTable.id,
    name: courtsTable.name,
    sportType: courtsTable.sportType,
  },
};

const currentLocalDate = () => {
  const now = new Date();
  const year = now.getFullYear();
  const month = String(now.getMonth() + 1).padStart(2, "0");
  const day = String(now.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
};

export class BookingController {
  constructor(private readonly database: typeof db = db) {}

  create = async (req: AuthRequest, res: Response) => {
    if (!req.user) {
      return res.status(401).json({
        success: false,
        message: "Authentication required",
      });
    }
    if (req.user.role !== "user") {
      return res.status(403).json({
        success: false,
        message: "Only users can create bookings",
      });
    }

    try {
      const input = createBookingSchema.parse(req.body);
      const [initialCourt] = await this.database
        .select({
          id: courtsTable.id,
          venueId: courtsTable.venueId,
        })
        .from(courtsTable)
        .where(eq(courtsTable.id, input.court_id));

      if (!initialCourt) {
        return res.status(404).json({
          success: false,
          message: "Court not found",
        });
      }

      const result = await this.database.transaction(async (transaction) => {
        const [venue] = await transaction
          .select()
          .from(venuesTable)
          .where(eq(venuesTable.id, initialCourt.venueId))
          .for("update");
        if (!venue) {
          return {
            kind: "error" as const,
            status: 404,
            message: "Venue not found",
          } as const;
        }

        const [court] = await transaction
          .select()
          .from(courtsTable)
          .where(eq(courtsTable.id, input.court_id))
          .for("update");
        if (!court || court.venueId !== venue.id) {
          return {
            kind: "error" as const,
            status: 404,
            message: "Court not found",
          } as const;
        }
        if (court.status !== "active") {
          return {
            kind: "error" as const,
            status: 409,
            message: "Court is not active",
          } as const;
        }
        if (input.booking_date < currentLocalDate()) {
          return {
            kind: "error" as const,
            status: 400,
            message: "booking_date cannot be in the past",
          } as const;
        }

        const startMinute = input.start_hour * 60;
        const endMinute = (input.start_hour + input.duration_hours) * 60;
        if (
          !isWithinVenueOperatingHours(
            venue.openHour,
            venue.closeHour,
            startMinute,
            endMinute,
          )
        ) {
          return {
            kind: "error" as const,
            status: 400,
            message: "Booking must be within venue operating hours",
          } as const;
        }

        const totalPrice = court.pricePerHour * input.duration_hours;
        if (!Number.isSafeInteger(totalPrice) || totalPrice > 2_147_483_647) {
          return {
            kind: "error" as const,
            status: 400,
            message: "Booking price is out of range",
          } as const;
        }

        const existingBookings = await transaction
          .select({
            courtId: bookingsTable.courtId,
            startHour: bookingsTable.startHour,
            durationHours: bookingsTable.durationHours,
            status: bookingsTable.status,
          })
          .from(bookingsTable)
          .where(
            and(
              eq(bookingsTable.venueId, venue.id),
              eq(bookingsTable.bookingDate, input.booking_date),
              inArray(bookingsTable.status, ["pending", "paid"]),
            ),
          );
        const conflicts = getBookingConflicts(
          existingBookings,
          court.id,
          startMinute,
          endMinute,
        );
        if (
          conflicts.hasCourtConflict ||
          conflicts.hasUnassignedVenueConflict
        ) {
          return {
            kind: "error" as const,
            status: 409,
            message: conflicts.hasUnassignedVenueConflict
              ? "A legacy venue-wide booking conflicts with this time"
              : "Court is already booked for this time",
          } as const;
        }

        const [booking] = await transaction
          .insert(bookingsTable)
          .values({
            userId: req.user!.id,
            venueId: venue.id,
            courtId: court.id,
            bookingDate: input.booking_date,
            startHour: input.start_hour,
            durationHours: input.duration_hours,
            totalPrice,
            status: "pending",
          })
          .returning();
        if (!booking) {
          throw new Error("Booking insert returned no result");
        }

        return { kind: "success" as const, booking } as const;
      });

      if (result.kind === "error") {
        return res.status(result.status).json({
          success: false,
          message: result.message,
        });
      }

      return res.status(201).json({
        success: true,
        message: "Booking created successfully",
        data: { booking: result.booking },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to create booking");
    }
  };

  getMine = async (req: AuthRequest, res: Response) => {
    if (!req.user) {
      return res.status(401).json({
        success: false,
        message: "Authentication required",
      });
    }

    try {
      const bookings = await this.database
        .select(bookingSelection)
        .from(bookingsTable)
        .innerJoin(venuesTable, eq(bookingsTable.venueId, venuesTable.id))
        .innerJoin(usersTable, eq(bookingsTable.userId, usersTable.id))
        .leftJoin(courtsTable, eq(bookingsTable.courtId, courtsTable.id))
        .where(eq(bookingsTable.userId, req.user.id))
        .orderBy(desc(bookingsTable.bookingDate), desc(bookingsTable.startHour));

      return res.status(200).json({
        success: true,
        message: "User bookings fetched successfully",
        data: { bookings },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to fetch user bookings");
    }
  };

  getOwnerBookings = async (req: AuthRequest, res: Response) => {
    if (!req.user) {
      return res.status(401).json({
        success: false,
        message: "Authentication required",
      });
    }

    try {
      const bookings = await this.database
        .select(bookingSelection)
        .from(bookingsTable)
        .innerJoin(venuesTable, eq(bookingsTable.venueId, venuesTable.id))
        .innerJoin(usersTable, eq(bookingsTable.userId, usersTable.id))
        .leftJoin(courtsTable, eq(bookingsTable.courtId, courtsTable.id))
        .where(eq(venuesTable.ownerId, req.user.id))
        .orderBy(desc(bookingsTable.bookingDate), desc(bookingsTable.startHour));

      return res.status(200).json({
        success: true,
        message: "Owner bookings fetched successfully",
        data: { bookings },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to fetch owner bookings");
    }
  };

  cancel = async (req: AuthRequest, res: Response) => {
    if (!req.user) {
      return res.status(401).json({
        success: false,
        message: "Authentication required",
      });
    }

    try {
      cancelBookingBodySchema.parse(req.body ?? {});
      const { id } = bookingIdParamSchema.parse(req.params);
      const [booking] = await this.database
        .select()
        .from(bookingsTable)
        .where(
          and(
            eq(bookingsTable.id, id),
            eq(bookingsTable.userId, req.user.id),
          ),
        )
        .limit(1);

      if (!booking) {
        return res.status(404).json({
          success: false,
          message: "Booking not found",
        });
      }
      if (booking.status !== "pending") {
        return res.status(409).json({
          success: false,
          message: "Only pending bookings can be cancelled",
        });
      }

      const [cancelledBooking] = await this.database
        .update(bookingsTable)
        .set({ status: "cancelled" })
        .where(
          and(
            eq(bookingsTable.id, id),
            eq(bookingsTable.userId, req.user.id),
            eq(bookingsTable.status, "pending"),
          ),
        )
        .returning();
      if (!cancelledBooking) {
        return res.status(409).json({
          success: false,
          message: "Booking status changed; refresh and try again",
        });
      }

      return res.status(200).json({
        success: true,
        message: "Booking cancelled successfully",
        data: { booking: cancelledBooking },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to cancel booking");
    }
  };
}

export default new BookingController();
