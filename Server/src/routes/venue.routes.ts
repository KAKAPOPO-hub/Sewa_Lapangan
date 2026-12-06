import { Router } from "express";
import venueController from "../controller/venue.controller";
import { authenticate, requireOwner } from "../middleware/auth.middleware";
import { uploadSingleImage } from "../middleware/upload.middleware";

const venueRoutes = Router();

venueRoutes.get("/", venueController.getAll);
venueRoutes.get("/me", authenticate, requireOwner, venueController.getMine);
venueRoutes.get("/:id", venueController.getById);
venueRoutes.post(
  "/",
  authenticate,
  requireOwner,
  uploadSingleImage,
  venueController.create,
);
venueRoutes.patch(
  "/:id",
  authenticate,
  requireOwner,
  uploadSingleImage,
  venueController.update,
);
venueRoutes.delete("/:id", authenticate, requireOwner, venueController.delete);

export default venueRoutes;
