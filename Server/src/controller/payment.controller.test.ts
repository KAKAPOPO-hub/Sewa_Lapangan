import assert from "node:assert/strict";
import test from "node:test";
import type { Response } from "express";
import type { db } from "../config/db";
import { bookingsTable, paymentsTable } from "../config/schema";
import type { AuthRequest } from "../middleware/auth.middleware";
import { PaymentController } from "./payment.controller";

type Booking = {
  id: number;
  userId: number;
  totalPrice: number;
  status: "pending" | "paid" | "cancelled";
};
type Payment = {
  id: number;
  bookingId: number;
  amount: number;
  status: "pending" | "success" | "failed";
};

class FakeSelect implements PromiseLike<any[]> {
  private table: unknown;
  private id = 0;
  constructor(private readonly database: FakeDatabase) {}
  from(table: unknown) { this.table = table; return this; }
  where(condition: unknown) {
    const arg = condition as { params?: number[] };
    this.id = arg.params?.[0] ?? this.id;
    return this;
  }
  limit() { return this; }
  for() { return this; }
  then<TResult1 = any[], TResult2 = never>(
    onfulfilled?: ((value: any[]) => TResult1 | PromiseLike<TResult1>) | null,
    onrejected?: ((reason: unknown) => TResult2 | PromiseLike<TResult2>) | null,
  ) {
    let result: any[] = [];
    if (this.table === paymentsTable) {
      const payment = this.database.payment;
      if (this.id === 0 || payment.id === this.id) result = [payment];
    } else if (this.table === bookingsTable) {
      const booking = this.database.booking;
      if (this.id === 0 || booking.id === this.id) result = [booking];
    }
    return Promise.resolve(result).then(onfulfilled, onrejected);
  }
}

class FakeDatabase {
  booking: Booking = { id: 21, userId: 7, totalPrice: 125000, status: "pending" };
  payment: Payment = { id: 31, bookingId: 21, amount: 125000, status: "pending" };
  failBookingUpdate = false;
  private queue: Promise<void> = Promise.resolve();

  select() { return new FakeSelect(this); }
  transaction<T>(callback: (transaction: any) => Promise<T>): Promise<T> {
    const run = this.queue.then(async () => {
      const bookingSnapshot = { ...this.booking };
      const paymentSnapshot = { ...this.payment };
      try {
        return await callback(this);
      } catch (error) {
        this.booking = bookingSnapshot;
        this.payment = paymentSnapshot;
        throw error;
      }
    });
    this.queue = run.then(() => undefined, () => undefined);
    return run;
  }
  update(table: unknown) {
    return {
      set: (values: Record<string, unknown>) => ({
        where: () => ({
          returning: async () => {
            if (table === paymentsTable) {
              Object.assign(this.payment, values);
              return [this.payment];
            }
            if (this.failBookingUpdate) throw new Error("booking update failed");
            Object.assign(this.booking, values);
            return [this.booking];
          },
        }),
      }),
    };
  }
  asDrizzle() { return this as unknown as typeof db; }
}

const makeResponse = () => {
  const response = {
    statusCode: 200,
    body: undefined as unknown,
    status(code: number) { this.statusCode = code; return this; },
    json(body: unknown) { this.body = body; return this; },
  };
  return response as unknown as Response & typeof response;
};

const payRequest = (userId: number): AuthRequest =>
  ({ user: { id: userId, role: "user" }, params: { id: "31" } }) as unknown as AuthRequest;

test("Dummy payment uses database amount and marks both records paid atomically", async () => {
  const database = new FakeDatabase();
  database.payment.amount = 1;
  const controller = new PaymentController(database.asDrizzle());
  const response = makeResponse();
  await controller.pay(payRequest(7), response);
  assert.equal(response.statusCode, 200, JSON.stringify(response.body));
  assert.equal(database.payment.status, "success");
  assert.equal(database.booking.status, "paid");
  assert.equal(database.payment.amount, database.booking.totalPrice);
});

test("A user cannot pay another user's booking", async () => {
  const database = new FakeDatabase();
  await new PaymentController(database.asDrizzle()).pay(payRequest(404), makeResponse());
  assert.equal(database.booking.status, "pending");
  assert.equal(database.payment.status, "pending");
});

test("A paid booking cannot be paid twice", async () => {
  const database = new FakeDatabase();
  const controller = new PaymentController(database.asDrizzle());
  const first = makeResponse();
  await controller.pay(payRequest(7), first);
  const second = makeResponse();
  await controller.pay(payRequest(7), second);
  assert.equal(first.statusCode, 200);
  assert.equal(second.statusCode, 409);
});

test("A cancelled booking cannot be paid", async () => {
  const database = new FakeDatabase();
  database.booking.status = "cancelled";
  const response = makeResponse();
  await new PaymentController(database.asDrizzle()).pay(payRequest(7), response);
  assert.equal(response.statusCode, 409);
  assert.equal(database.payment.status, "pending");
});

test("Concurrent payment requests are processed once", async () => {
  const database = new FakeDatabase();
  const controller = new PaymentController(database.asDrizzle());
  const responses = [makeResponse(), makeResponse()];
  await Promise.all([
    controller.pay(payRequest(7), responses[0]),
    controller.pay(payRequest(7), responses[1]),
  ]);
  assert.deepEqual(responses.map((item) => item.statusCode).sort(), [200, 409]);
  assert.equal(database.payment.status, "success");
  assert.equal(database.booking.status, "paid");
});

test("Booking update failure rolls back payment status", async () => {
  const database = new FakeDatabase();
  database.failBookingUpdate = true;
  const response = makeResponse();
  await new PaymentController(database.asDrizzle()).pay(payRequest(7), response);
  assert.equal(database.payment.status, "pending");
  assert.equal(database.booking.status, "pending");
});
