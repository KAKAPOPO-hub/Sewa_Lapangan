import { Router } from "express";
import paymentController from "../controller/payment.controller";
import { authenticate, requireUser } from "../middleware/auth.middleware";

const paymentRoutes = Router();

paymentRoutes.get(
  "/me",
  authenticate,
  requireUser,
  paymentController.getMine,
);
paymentRoutes.get(
  "/me/:id",
  authenticate,
  requireUser,
  paymentController.getMineById,
);
paymentRoutes.post(
  "/:id/pay",
  authenticate,
  requireUser,
  paymentController.pay,
);

export default paymentRoutes;
