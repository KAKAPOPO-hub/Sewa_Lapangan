import { and, eq, lt, sql } from "drizzle-orm";
import { db } from "../config/db";
import { bookingsTable, paymentsTable } from "../config/schema";

type DatabaseTransaction = Parameters<
  Parameters<typeof db.transaction>[0]
>[0];

export const expireUnpaidBookings = async (
  transaction: DatabaseTransaction,
  filters: { venueId?: number; userId?: number } = {},
) => {
  const conditions = [
    eq(bookingsTable.status, "pending"),
    lt(
      bookingsTable.createdAt,
      sql`CURRENT_TIMESTAMP - INTERVAL '15 minutes'`,
    ),
  ];
  if (filters.venueId !== undefined) {
    conditions.push(eq(bookingsTable.venueId, filters.venueId));
  }
  if (filters.userId !== undefined) {
    conditions.push(eq(bookingsTable.userId, filters.userId));
  }

  const expiredCandidates = await transaction
    .select({
      id: bookingsTable.id,
      venueId: bookingsTable.venueId,
    })
    .from(bookingsTable)
    .where(and(...conditions))
    .for("update");

  for (const candidate of expiredCandidates) {
    const [payment] = await transaction
      .select()
      .from(paymentsTable)
      .where(eq(paymentsTable.bookingId, candidate.id))
      .for("update");
    await transaction
      .update(bookingsTable)
      .set({ status: "cancelled" })
      .where(
        and(
          eq(bookingsTable.id, candidate.id),
          eq(bookingsTable.status, "pending"),
        ),
      );
    if (payment) {
      await transaction
        .update(paymentsTable)
        .set({
          status: "failed",
          updatedAt: new Date(),
        })
        .where(
          and(
            eq(paymentsTable.id, payment.id),
            eq(paymentsTable.status, "pending"),
          ),
        );
    }
  }
};
