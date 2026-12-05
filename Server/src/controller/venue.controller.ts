import type { Response } from "express";
import { eq } from "drizzle-orm";
import { z } from "zod";
import { db } from "../config/db";
import { venuesTable } from "../config/schema";
import type { AuthRequest } from "../middleware/auth.middleware";
import {
  createVenueSchema,
  updateVenueSchema,
} from "../validations/venue.validation";
import { sendApiError } from "../utils/api-error";
import {
  deleteFromCloudinary,
  uploadToCloudinary,
} from "../services/cloudinary.service";

const venueIdSchema = z.coerce.number().int().positive();
const venueQuerySchema = z.object({
  category: z.string().trim().min(1).optional(),
});

const cleanupUploadedImage = async (publicId?: string) => {
  if (!publicId) {
    return;
  }

  try {
    await deleteFromCloudinary(publicId);
  } catch (error) {
    console.error("Failed to clean up uploaded venue image:", error);
  }
};

export class VenueController {
  getAll = async (req: AuthRequest, res: Response) => {
    try {
      const { category } = venueQuerySchema.parse(req.query);
      const venues = await db
        .select()
        .from(venuesTable)
        .where(category ? eq(venuesTable.category, category) : undefined);

      return res.status(200).json({
        success: true,
        message: "Venues fetched successfully",
        data: { venues },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to fetch venues");
    }
  };

  getById = async (req: AuthRequest, res: Response) => {
    try {
      const id = venueIdSchema.parse(req.params.id);
      const venue = await db.query.venuesTable.findFirst({
        where: eq(venuesTable.id, id),
      });

      if (!venue) {
        return res.status(404).json({
          success: false,
          message: "Venue not found",
        });
      }

      return res.status(200).json({
        success: true,
        message: "Venue fetched successfully",
        data: { venue },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to fetch venue");
    }
  };

  create = async (req: AuthRequest, res: Response) => {
    let uploadedImage: Awaited<ReturnType<typeof uploadToCloudinary>> | undefined;

    try {
      const validatedData = createVenueSchema.parse(req.body);
      if (req.file) {
        uploadedImage = await uploadToCloudinary(req.file.buffer);
      }

      const [venue] = await db
        .insert(venuesTable)
        .values({
          ...validatedData,
          ...(uploadedImage && {
            imageUrl: uploadedImage.secure_url,
            imagePublicId: uploadedImage.public_id,
          }),
          ownerId: req.user!.id,
        })
        .returning();

      if (!venue) {
        throw new Error("Venue insert returned no result");
      }

      return res.status(201).json({
        success: true,
        message: "Venue created successfully",
        data: { venue },
      });
    } catch (error) {
      await cleanupUploadedImage(uploadedImage?.public_id);
      return sendApiError(res, error, "Failed to create venue");
    }
  };

  update = async (req: AuthRequest, res: Response) => {
    let uploadedImage: Awaited<ReturnType<typeof uploadToCloudinary>> | undefined;

    try {
      const id = venueIdSchema.parse(req.params.id);
      const venue = await db.query.venuesTable.findFirst({
        where: eq(venuesTable.id, id),
      });

      if (!venue) {
        return res.status(404).json({
          success: false,
          message: "Venue not found",
        });
      }

      if (venue.ownerId !== req.user!.id) {
        return res.status(403).json({
          success: false,
          message: "You do not own this venue",
        });
      }

      const validatedData = updateVenueSchema.parse(req.body);
      const openHour = validatedData.openHour ?? venue.openHour;
      const closeHour = validatedData.closeHour ?? venue.closeHour;

      if (closeHour <= openHour) {
        return res.status(400).json({
          success: false,
          message: "closeHour must be greater than openHour",
        });
      }

      if (req.file) {
        uploadedImage = await uploadToCloudinary(req.file.buffer);
      }

      const [updatedVenue] = await db
        .update(venuesTable)
        .set({
          ...validatedData,
          ...(uploadedImage && {
            imageUrl: uploadedImage.secure_url,
            imagePublicId: uploadedImage.public_id,
          }),
        })
        .where(eq(venuesTable.id, id))
        .returning();

      if (!updatedVenue) {
        await cleanupUploadedImage(uploadedImage?.public_id);
        return res.status(404).json({
          success: false,
          message: "Venue not found",
        });
      }

      let cleanupWarning = false;
      if (uploadedImage && venue.imagePublicId) {
        try {
          await deleteFromCloudinary(venue.imagePublicId);
        } catch (error) {
          cleanupWarning = true;
          console.error("Failed to delete replaced venue image:", error);
        }
      }

      return res.status(200).json({
        success: true,
        message: cleanupWarning
          ? "Venue updated, but the previous image could not be deleted"
          : "Venue updated successfully",
        data: { venue: updatedVenue },
      });
    } catch (error) {
      await cleanupUploadedImage(uploadedImage?.public_id);
      return sendApiError(res, error, "Failed to update venue");
    }
  };

  delete = async (req: AuthRequest, res: Response) => {
    try {
      const id = venueIdSchema.parse(req.params.id);
      const venue = await db.query.venuesTable.findFirst({
        where: eq(venuesTable.id, id),
      });

      if (!venue) {
        return res.status(404).json({
          success: false,
          message: "Venue not found",
        });
      }

      if (venue.ownerId !== req.user!.id) {
        return res.status(403).json({
          success: false,
          message: "You do not own this venue",
        });
      }

      const [deletedVenue] = await db
        .delete(venuesTable)
        .where(eq(venuesTable.id, id))
        .returning();

      if (!deletedVenue) {
        return res.status(404).json({
          success: false,
          message: "Venue not found",
        });
      }

      let cleanupWarning = false;
      if (venue.imagePublicId) {
        try {
          await deleteFromCloudinary(venue.imagePublicId);
        } catch (error) {
          cleanupWarning = true;
          console.error("Failed to delete removed venue image:", error);
        }
      }

      return res.status(200).json({
        success: true,
        message: cleanupWarning
          ? "Venue deleted, but its image could not be deleted"
          : "Venue deleted successfully",
        data: { venue: deletedVenue },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to delete venue");
    }
  };
}

export default new VenueController();
