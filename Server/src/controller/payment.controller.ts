import type { Response } from "express";
import { and, desc, eq } from "drizzle-orm";
import { db } from "../config/db";
import {
  bookingsTable,
  courtsTable,
  paymentsTable,
  venuesTable,
} from "../config/schema";
import type { AuthRequest } from "../middleware/auth.middleware";
import { expireUnpaidBookings } from "../services/booking-expiration.service";
import { sendApiError } from "../utils/api-error";
import { paymentIdParamSchema } from "../validations/payment.validation";

const paymentDetailSelection = {
  id: paymentsTable.id,
  bookingId: paymentsTable.bookingId,
  paymentMethod: paymentsTable.paymentMethod,
  amount: paymentsTable.amount,
  status: paymentsTable.status,
  transactionNumber: paymentsTable.transactionNumber,
  createdAt: paymentsTable.createdAt,
  updatedAt: paymentsTable.updatedAt,
  booking: {
    id: bookingsTable.id,
    userId: bookingsTable.userId,
    venueId: bookingsTable.venueId,
    courtId: bookingsTable.courtId,
    bookingDate: bookingsTable.bookingDate,
    startHour: bookingsTable.startHour,
    durationHours: bookingsTable.durationHours,
    totalPrice: bookingsTable.totalPrice,
    status: bookingsTable.status,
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

export class PaymentController {
  constructor(private readonly database: typeof db = db) {}

  private paymentDetails() {
    return this.database
      .select(paymentDetailSelection)
      .from(paymentsTable)
      .innerJoin(bookingsTable, eq(paymentsTable.bookingId, bookingsTable.id))
      .innerJoin(venuesTable, eq(bookingsTable.venueId, venuesTable.id))
      .leftJoin(courtsTable, eq(bookingsTable.courtId, courtsTable.id));
  }

  getMine = async (req: AuthRequest, res: Response) => {
    if (!req.user) {
      return res.status(401).json({ success: false, message: "Authentication required" });
    }
    try {
      await this.database.transaction((transaction) =>
        expireUnpaidBookings(transaction, { userId: req.user!.id }),
      );
      const payments = await this.paymentDetails()
        .where(eq(bookingsTable.userId, req.user.id))
        .orderBy(desc(paymentsTable.createdAt));
      return res.status(200).json({
        success: true,
        message: "User payments fetched successfully",
        data: { payments },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to fetch user payments");
    }
  };

  getMineById = async (req: AuthRequest, res: Response) => {
    if (!req.user) {
      return res.status(401).json({ success: false, message: "Authentication required" });
    }
    try {
      const { id } = paymentIdParamSchema.parse(req.params);
      await this.database.transaction((transaction) =>
        expireUnpaidBookings(transaction, { userId: req.user!.id }),
      );
      const [payment] = await this.paymentDetails()
        .where(and(eq(paymentsTable.id, id), eq(bookingsTable.userId, req.user.id)))
        .limit(1);
      if (!payment) {
        return res.status(404).json({ success: false, message: "Payment not found" });
      }
      return res.status(200).json({
        success: true,
        message: "Payment invoice fetched successfully",
        data: { payment },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to fetch Payment invoice");
    }
  };

  pay = async (req: AuthRequest, res: Response) => {
    if (!req.user) {
      return res.status(401).json({ success: false, message: "Authentication required" });
    }
    try {
      const { id } = paymentIdParamSchema.parse(req.params);
      const result = await this.database.transaction(async (transaction) => {
        const [payment] = await transaction
          .select()
          .from(paymentsTable)
          .where(eq(paymentsTable.id, id))
          .for("update");
        if (!payment) return { kind: "not_found" as const };

        const [booking] = await transaction
          .select()
          .from(bookingsTable)
          .where(eq(bookingsTable.id, payment.bookingId))
          .for("update");
        if (!booking) return { kind: "not_found" as const };
        if (booking.userId !== req.user!.id) return { kind: "forbidden" as const };
        if (booking.status === "cancelled") return { kind: "cancelled" as const };
        if (booking.status === "paid") return { kind: "already_paid" as const };
        if (booking.status !== "pending") return { kind: "booking_closed" as const };
        if (payment.status === "success") return { kind: "already_paid" as const };
        if (payment.status !== "pending") return { kind: "payment_closed" as const };

        const now = new Date();
        const [updatedPayment] = await transaction
          .update(paymentsTable)
          .set({
            amount: booking.totalPrice,
            status: "success",
            updatedAt: now,
          })
          .where(and(eq(paymentsTable.id, payment.id), eq(paymentsTable.status, "pending")))
          .returning();
        if (!updatedPayment) return { kind: "already_paid" as const };

        const [updatedBooking] = await transaction
          .update(bookingsTable)
          .set({ status: "paid" })
          .where(and(eq(bookingsTable.id, booking.id), eq(bookingsTable.status, "pending")))
          .returning();
        if (!updatedBooking) {
          throw new Error("Booking update did not complete");
        }

        return { kind: "success" as const, payment: updatedPayment, booking: updatedBooking };
      });

      if (result.kind !== "success") {
        const status =
          result.kind === "forbidden" ? 403 :
          result.kind === "not_found" ? 404 : 409;
        const message =
          result.kind === "forbidden" ? "You can only pay your own booking" :
          result.kind === "cancelled" ? "Cancelled Booking cannot be paid" :
          result.kind === "already_paid" ? "Payment has already been completed" :
          result.kind === "payment_closed" ? "Payment is no longer pending" :
          result.kind === "booking_closed" ? "Booking is no longer pending" :
          "Payment not found";
        return res.status(status).json({ success: false, message });
      }

      return res.status(200).json({
        success: true,
        message: "Dummy payment completed successfully",
        data: { payment: result.payment, booking: result.booking },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to process Dummy Payment");
    }
  };
}

export default new PaymentController();
