import { Router } from "express";
import bookingController from "../controller/booking.controller";
import {
  authenticate,
  requireOwner,
  requireUser,
} from "../middleware/auth.middleware";

const bookingRoutes = Router();

bookingRoutes.post(
  "/bookings",
  authenticate,
  requireUser,
  bookingController.create,
);
bookingRoutes.get(
  "/bookings/me",
  authenticate,
  requireUser,
  bookingController.getMine,
);
bookingRoutes.patch(
  "/bookings/:id/cancel",
  authenticate,
  requireUser,
  bookingController.cancel,
);
bookingRoutes.get(
  "/owner/bookings",
  authenticate,
  requireOwner,
  bookingController.getOwnerBookings,
);

export default bookingRoutes;
