import { Router } from "express";
import courtController from "../controller/court.controller";
import { authenticate, requireOwner } from "../middleware/auth.middleware";
import { uploadSingleImage } from "../middleware/upload.middleware";

const courtRoutes = Router();

courtRoutes.get("/venues/:venueId/courts", courtController.getByVenue);
courtRoutes.post(
  "/venues/:venueId/courts",
  authenticate,
  requireOwner,
  uploadSingleImage,
  courtController.create,
);
courtRoutes.get("/courts/:id", courtController.getById);
courtRoutes.patch(
  "/courts/:id",
  authenticate,
  requireOwner,
  courtController.update,
);
courtRoutes.delete(
  "/courts/:id",
  authenticate,
  requireOwner,
  courtController.delete,
);
courtRoutes.get(
  "/courts/:courtId/schedules",
  courtController.getSchedules,
);
courtRoutes.put(
  "/courts/:courtId/schedules/:dayOfWeek",
  authenticate,
  requireOwner,
  courtController.upsertSchedule,
);
courtRoutes.get(
  "/courts/:courtId/availability",
  courtController.checkAvailability,
);
courtRoutes.get(
  "/courts/:courtId/booked-slots",
  courtController.getBookedSlots,
);

export default courtRoutes;
