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
  bookedSlotsQuerySchema,
  createCourtSchema,
  idParamSchema,
  scheduleParamsSchema,
  updateCourtSchema,
  upsertScheduleSchema,
  venueIdParamSchema,
} from "../validations/court.validation";
import { sendApiError } from "../utils/api-error";
import {
  getBookingConflicts,
  isWithinVenueOperatingHours,
} from "../utils/time";
import {
  deleteFromCloudinary,
  uploadToCloudinary,
} from "../services/cloudinary.service";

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

const cleanupUploadedImage = async (publicId?: string) => {
  if (!publicId) {
    return;
  }

  try {
    await deleteFromCloudinary(publicId);
  } catch (error) {
    console.error("Failed to clean up uploaded court image:", error);
  }
};

const getCloudinaryPublicId = (imageUrl: string): string | undefined => {
  try {
    const url = new URL(imageUrl);
    if (url.hostname !== "res.cloudinary.com") {
      return undefined;
    }

    const pathSegments = url.pathname.split("/").filter(Boolean);
    const uploadIndex = pathSegments.findIndex(
      (segment, index) =>
        segment === "upload" && pathSegments[index - 1] === "image",
    );
    if (uploadIndex < 0) {
      return undefined;
    }

    const versionIndex = pathSegments.findIndex(
      (segment, index) => index > uploadIndex && /^v\d+$/.test(segment),
    );
    if (versionIndex < 0 || versionIndex === pathSegments.length - 1) {
      return undefined;
    }

    const assetPath = decodeURIComponent(
      pathSegments.slice(versionIndex + 1).join("/"),
    );
    const publicId = assetPath.replace(/\.[^/.]+$/, "");
    return publicId || undefined;
  } catch {
    return undefined;
  }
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
    let uploadedImage: Awaited<ReturnType<typeof uploadToCloudinary>> | undefined;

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

      if (!req.file) {
        return res.status(400).json({
          success: false,
          message: "Court image is required",
          data: null,
        });
      }

      uploadedImage = await uploadToCloudinary(
        req.file.buffer,
        "lapangan/courts",
      );

      const [court] = await db
        .insert(courtsTable)
        .values({
          ...values,
          venueId,
          imageUrl: uploadedImage.secure_url,
        })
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
      await cleanupUploadedImage(uploadedImage?.public_id);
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

  delete = async (req: AuthRequest, res: Response) => {
    try {
      const { id } = idParamSchema.parse(req.params);
      const result = await getCourtAndVenue(id);
      if (!result) {
        return res.status(404).json({ success: false, message: "Court not found" });
      }
      if (!hasOwnerAccess(req, res, result.venue.ownerId)) {
        return res;
      }

      const [deletedCourt] = await db
        .delete(courtsTable)
        .where(eq(courtsTable.id, id))
        .returning();
      if (!deletedCourt) {
        return res.status(404).json({ success: false, message: "Court not found" });
      }

      let cleanupWarning = false;
      if (deletedCourt.imageUrl) {
        const publicId = getCloudinaryPublicId(deletedCourt.imageUrl);
        if (!publicId) {
          cleanupWarning = true;
          console.error("Could not determine Cloudinary public ID for deleted court image");
        } else {
          try {
            await deleteFromCloudinary(publicId);
          } catch (error) {
            cleanupWarning = true;
            console.error("Failed to delete removed court image:", error);
          }
        }
      }

      return res.status(200).json({
        success: true,
        message: cleanupWarning
          ? "Court deleted, but its image could not be deleted"
          : "Court deleted successfully",
        data: { court: deletedCourt },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to delete court");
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

  getBookedSlots = async (req: AuthRequest, res: Response) => {
    try {
      const { courtId } = courtIdParamSchema.parse(req.params);
      const { date } = bookedSlotsQuerySchema.parse(req.query);
      const result = await getCourtAndVenue(courtId);
      if (!result) {
        return res.status(404).json({
          success: false,
          message: "Court not found",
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

      const slots = bookings
        .filter(
          (booking) =>
            booking.courtId === result.court.id || booking.courtId === null,
        )
        .flatMap((booking) =>
          Array.from({ length: booking.durationHours }, (_, index) => {
            const startHour = booking.startHour + index;
            return {
              startHour,
              endHour: startHour + 1,
              scope: booking.courtId === null ? "venue" : "court",
            };
          }),
        )
        .filter((slot) => slot.startHour >= 0 && slot.endHour <= 24)
        .sort((left, right) => left.startHour - right.startHour);

      return res.status(200).json({
        success: true,
        message: "Booked slots fetched successfully",
        data: { slots },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to fetch booked slots");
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

      const startMinute = toMinutes(startTime);
      const endMinute = toMinutes(endTime);
      if (
        !isWithinVenueOperatingHours(
          result.venue.openHour,
          result.venue.closeHour,
          startMinute,
          endMinute,
        )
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
          status: bookingsTable.status,
        })
        .from(bookingsTable)
        .where(
          and(
            eq(bookingsTable.venueId, result.venue.id),
            eq(bookingsTable.bookingDate, date),
            inArray(bookingsTable.status, ["pending", "paid"]),
          ),
        );
      const { hasCourtConflict, hasUnassignedVenueConflict } =
        getBookingConflicts(bookings, result.court.id, startMinute, endMinute);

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
