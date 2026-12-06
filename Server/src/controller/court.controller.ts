import type { Response } from "express";
import { and, asc, eq, inArray } from "drizzle-orm";
import { z } from "zod";
import { db } from "../config/db";
import {
  bookingsTable,
  courtSchedulesTable,
  courtsTable,
  venuesTable,
} from "../config/schema";
import type { AuthRequest } from "../middleware/auth.middleware";
import {
  availabilityQuerySchema,
  createCourtSchema,
  idParamSchema,
  scheduleParamsSchema,
  updateCourtSchema,
  upsertScheduleSchema,
  venueIdParamSchema,
} from "../validations/court.validation";
import { sendApiError } from "../utils/api-error";
import { intervalsOverlap } from "../utils/time";

const courtIdParamSchema = z.object({
  courtId: z.coerce.number().int().positive(),
});

const getCourtAndVenue = async (courtId: number) => {
  const court = await db.query.courtsTable.findFirst({
    where: eq(courtsTable.id, courtId),
  });
  if (!court) {
    return undefined;
  }

  const venue = await db.query.venuesTable.findFirst({
    where: eq(venuesTable.id, court.venueId),
  });
  return venue ? { court, venue } : undefined;
};

const hasOwnerAccess = (
  req: AuthRequest,
  res: Response,
  ownerId: number,
): boolean => {
  if (req.user?.id === ownerId) {
    return true;
  }
  res.status(403).json({
    success: false,
    message: "You do not own this venue",
  });
  return false;
};

const toMinutes = (timeValue: string) => {
  const [hours, minutes] = timeValue.split(":").map(Number);
  return hours * 60 + minutes;
};

export class CourtController {
  getByVenue = async (req: AuthRequest, res: Response) => {
    try {
      const { venueId } = venueIdParamSchema.parse(req.params);
      const venue = await db.query.venuesTable.findFirst({
        where: eq(venuesTable.id, venueId),
      });
      if (!venue) {
        return res.status(404).json({ success: false, message: "Venue not found" });
      }

      const courts = await db
        .select()
        .from(courtsTable)
        .where(eq(courtsTable.venueId, venueId))
        .orderBy(asc(courtsTable.id));

      return res.status(200).json({
        success: true,
        message: "Courts fetched successfully",
        data: { courts },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to fetch courts");
    }
  };

  getById = async (req: AuthRequest, res: Response) => {
    try {
      const { id } = idParamSchema.parse(req.params);
      const result = await getCourtAndVenue(id);
      if (!result) {
        return res.status(404).json({ success: false, message: "Court not found" });
      }

      return res.status(200).json({
        success: true,
        message: "Court fetched successfully",
        data: { court: result.court },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to fetch court");
    }
  };

  create = async (req: AuthRequest, res: Response) => {
    try {
      const { venueId } = venueIdParamSchema.parse(req.params);
      const values = createCourtSchema.parse(req.body);
      const venue = await db.query.venuesTable.findFirst({
        where: eq(venuesTable.id, venueId),
      });
      if (!venue) {
        return res.status(404).json({ success: false, message: "Venue not found" });
      }
      if (!hasOwnerAccess(req, res, venue.ownerId)) {
        return res;
      }

      const [court] = await db
        .insert(courtsTable)
        .values({ ...values, venueId })
        .returning();
      if (!court) {
        throw new Error("Court insert returned no result");
      }

      return res.status(201).json({
        success: true,
        message: "Court created successfully",
        data: { court },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to create court");
    }
  };

  update = async (req: AuthRequest, res: Response) => {
    try {
      const { id } = idParamSchema.parse(req.params);
      const values = updateCourtSchema.parse(req.body);
      const result = await getCourtAndVenue(id);
      if (!result) {
        return res.status(404).json({ success: false, message: "Court not found" });
      }
      if (!hasOwnerAccess(req, res, result.venue.ownerId)) {
        return res;
      }

      const [court] = await db
        .update(courtsTable)
        .set({ ...values, updatedAt: new Date() })
        .where(eq(courtsTable.id, id))
        .returning();
      if (!court) {
        return res.status(404).json({ success: false, message: "Court not found" });
      }

      return res.status(200).json({
        success: true,
        message: "Court updated successfully",
        data: { court },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to update court");
    }
  };

  deactivate = async (req: AuthRequest, res: Response) => {
    try {
      const { id } = idParamSchema.parse(req.params);
      const result = await getCourtAndVenue(id);
      if (!result) {
        return res.status(404).json({ success: false, message: "Court not found" });
      }
      if (!hasOwnerAccess(req, res, result.venue.ownerId)) {
        return res;
      }

      const [court] = await db
        .update(courtsTable)
        .set({ status: "inactive", updatedAt: new Date() })
        .where(eq(courtsTable.id, id))
        .returning();
      if (!court) {
        return res.status(404).json({ success: false, message: "Court not found" });
      }

      return res.status(200).json({
        success: true,
        message: "Court deactivated successfully",
        data: { court },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to deactivate court");
    }
  };

  getSchedules = async (req: AuthRequest, res: Response) => {
    try {
      const { courtId } = courtIdParamSchema.parse(req.params);
      const result = await getCourtAndVenue(courtId);
      if (!result) {
        return res.status(404).json({ success: false, message: "Court not found" });
      }

      const schedules = await db
        .select()
        .from(courtSchedulesTable)
        .where(eq(courtSchedulesTable.courtId, courtId))
        .orderBy(asc(courtSchedulesTable.dayOfWeek));

      return res.status(200).json({
        success: true,
        message: "Court schedules fetched successfully",
        data: { schedules },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to fetch court schedules");
    }
  };

  upsertSchedule = async (req: AuthRequest, res: Response) => {
    try {
      const { courtId, dayOfWeek } = scheduleParamsSchema.parse(req.params);
      const values = upsertScheduleSchema.parse(req.body);
      const result = await getCourtAndVenue(courtId);
      if (!result) {
        return res.status(404).json({ success: false, message: "Court not found" });
      }
      if (!hasOwnerAccess(req, res, result.venue.ownerId)) {
        return res;
      }

      const scheduleValues = {
        isOpen: values.isOpen,
        openTime: values.isOpen ? values.openTime ?? null : null,
        closeTime: values.isOpen ? values.closeTime ?? null : null,
        updatedAt: new Date(),
      };
      const [schedule] = await db
        .insert(courtSchedulesTable)
        .values({ ...scheduleValues, courtId, dayOfWeek })
        .onConflictDoUpdate({
          target: [courtSchedulesTable.courtId, courtSchedulesTable.dayOfWeek],
          set: scheduleValues,
        })
        .returning();
      if (!schedule) {
        throw new Error("Schedule upsert returned no result");
      }

      return res.status(200).json({
        success: true,
        message: "Court schedule saved successfully",
        data: { schedule },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to save court schedule");
    }
  };

  checkAvailability = async (req: AuthRequest, res: Response) => {
    try {
      const { courtId } = courtIdParamSchema.parse(req.params);
      const { date, startTime, endTime } = availabilityQuerySchema.parse(req.query);
      const result = await getCourtAndVenue(courtId);
      if (!result) {
        return res.status(404).json({ success: false, message: "Court not found" });
      }

      if (result.court.status !== "active") {
        return res.status(200).json({
          success: true,
          data: { available: false, reason: "court_inactive" },
        });
      }

      const dayOfWeek = new Date(`${date}T00:00:00.000Z`).getUTCDay();
      const schedule = await db.query.courtSchedulesTable.findFirst({
        where: and(
          eq(courtSchedulesTable.courtId, courtId),
          eq(courtSchedulesTable.dayOfWeek, dayOfWeek),
        ),
      });
      const startMinute = toMinutes(startTime);
      const endMinute = toMinutes(endTime);
      if (
        !schedule ||
        !schedule.isOpen ||
        !schedule.openTime ||
        !schedule.closeTime ||
        startMinute < toMinutes(schedule.openTime) ||
        endMinute > toMinutes(schedule.closeTime)
      ) {
        return res.status(200).json({
          success: true,
          data: { available: false, reason: "outside_operating_hours" },
        });
      }

      const bookings = await db
        .select({
          courtId: bookingsTable.courtId,
          startHour: bookingsTable.startHour,
          durationHours: bookingsTable.durationHours,
        })
        .from(bookingsTable)
        .where(
          and(
            eq(bookingsTable.venueId, result.venue.id),
            eq(bookingsTable.bookingDate, date),
            inArray(bookingsTable.status, ["pending", "paid"]),
          ),
        );
      const hasCourtConflict = bookings.some((booking) => {
        if (booking.courtId !== result.court.id) {
          return false;
        }
        const bookingStart = booking.startHour * 60;
        const bookingEnd = bookingStart + booking.durationHours * 60;
        return intervalsOverlap(startMinute, endMinute, bookingStart, bookingEnd);
      });
      const hasUnassignedVenueConflict = bookings.some((booking) => {
        if (booking.courtId !== null) {
          return false;
        }
        const bookingStart = booking.startHour * 60;
        const bookingEnd = bookingStart + booking.durationHours * 60;
        return intervalsOverlap(startMinute, endMinute, bookingStart, bookingEnd);
      });

      return res.status(200).json({
        success: true,
        message: "Court availability checked successfully",
        data: {
          available: !hasCourtConflict && !hasUnassignedVenueConflict,
          ...(hasCourtConflict && { reason: "booking_conflict" }),
          ...(!hasCourtConflict &&
            hasUnassignedVenueConflict && {
              reason: "unassigned_venue_booking_conflict",
            }),
          bookingConflictScope: hasUnassignedVenueConflict
            ? "venue_legacy"
            : "court",
        },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to check court availability");
    }
  };
}

export default new CourtController();
