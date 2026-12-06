import assert from "node:assert/strict";
import test from "node:test";
import type { Response } from "express";
import { PgDialect } from "drizzle-orm/pg-core";
import type { db } from "../config/db";
import {
  bookingsTable,
  courtsTable,
  paymentsTable,
  usersTable,
  venuesTable,
} from "../config/schema";
import type { AuthRequest } from "../middleware/auth.middleware";
import { requireOwner, requireUser } from "../middleware/auth.middleware";
import { BookingController } from "./booking.controller";

type FakeUser = { id: number; username: string };
type FakeVenue = {
  id: number;
  ownerId: number;
  name: string;
  address: string;
  openHour: number;
  closeHour: number;
};
type FakeCourt = {
  id: number;
  venueId: number;
  name: string;
  sportType: string;
  status: "active" | "inactive";
  pricePerHour: number;
};
type FakeBooking = {
  id: number;
  userId: number;
  venueId: number;
  courtId: number | null;
  bookingDate: string;
  startHour: number;
  durationHours: number;
  totalPrice: number;
  status: "pending" | "paid" | "cancelled";
  paymentProofUrl: string | null;
  createdAt: Date;
};
type FakePayment = {
  id: number;
  bookingId: number;
  paymentMethod: "bank_transfer" | "e_wallet" | "qris";
  amount: number;
  proofUrl: string | null;
  status: "pending" | "success" | "failed";
  transactionNumber: string;
  rejectionReason: string | null;
  verifiedAt: Date | null;
  createdAt: Date;
  updatedAt: Date;
};

class FakeSelect implements PromiseLike<any[]> {
  table: unknown;
  condition: unknown;
  readonly joins: unknown[] = [];

  constructor(
    private readonly database: FakeBookingDatabase,
    private readonly selection: unknown,
  ) {}

  from(table: unknown) {
    this.table = table;
    return this;
  }

  innerJoin(table: unknown) {
    this.joins.push(table);
    return this;
  }

  leftJoin(table: unknown) {
    this.joins.push(table);
    return this;
  }

  where(condition: unknown) {
    this.condition = condition;
    return this;
  }

  orderBy() {
    return this;
  }

  limit() {
    return this;
  }

  for() {
    this.database.lockRequests.push(this.table);
    return this;
  }

  then<TResult1 = any[], TResult2 = never>(
    onfulfilled?:
      | ((value: any[]) => TResult1 | PromiseLike<TResult1>)
      | null,
    onrejected?:
      | ((reason: unknown) => TResult2 | PromiseLike<TResult2>)
      | null,
  ): PromiseLike<TResult1 | TResult2> {
    return this.database
      .executeSelect(this, this.selection)
      .then(onfulfilled, onrejected);
  }
}

class FakeBookingDatabase {
  readonly users: FakeUser[] = [
    { id: 1, username: "user-one" },
    { id: 2, username: "user-two" },
  ];
  readonly venues: FakeVenue[] = [
    {
      id: 100,
      ownerId: 50,
      name: "Venue One",
      address: "Address One",
      openHour: 8,
      closeHour: 22,
    },
    {
      id: 200,
      ownerId: 60,
      name: "Venue Two",
      address: "Address Two",
      openHour: 8,
      closeHour: 22,
    },
  ];
  readonly courts: FakeCourt[] = [
    {
      id: 10,
      venueId: 100,
      name: "Court One",
      sportType: "badminton",
      status: "active",
      pricePerHour: 120000,
    },
    {
      id: 11,
      venueId: 100,
      name: "Court Two",
      sportType: "futsal",
      status: "active",
      pricePerHour: 200000,
    },
    {
      id: 20,
      venueId: 200,
      name: "Court Other Venue",
      sportType: "futsal",
      status: "active",
      pricePerHour: 150000,
    },
  ];
  readonly bookings: FakeBooking[] = [];
  readonly payments: FakePayment[] = [];
  readonly lockRequests: unknown[] = [];
  private readonly dialect = new PgDialect();
  private transactionTail: Promise<void> = Promise.resolve();
  private nextBookingId = 1;
  private nextPaymentId = 1;
  failPaymentInsert = false;

  select(selection?: unknown) {
    return new FakeSelect(this, selection);
  }

  async transaction<T>(callback: (transaction: any) => Promise<T>): Promise<T> {
    const previous = this.transactionTail;
    let release = () => {};
    this.transactionTail = new Promise<void>((resolve) => {
      release = resolve;
    });
    await previous;
    const bookingCount = this.bookings.length;
    const paymentCount = this.payments.length;
    const nextBookingId = this.nextBookingId;
    const nextPaymentId = this.nextPaymentId;
    try {
      return await callback(this);
    } catch (error) {
      this.bookings.splice(bookingCount);
      this.payments.splice(paymentCount);
      this.nextBookingId = nextBookingId;
      this.nextPaymentId = nextPaymentId;
      throw error;
    } finally {
      release();
    }
  }

  insert(table: unknown) {
    return {
      values: (values: Record<string, unknown>) => ({
        returning: async () => {
          if (table === paymentsTable) {
            if (this.failPaymentInsert) {
              throw new Error("Payment insert failed");
            }
            const now = new Date();
            const payment: FakePayment = {
              ...(values as Omit<FakePayment, "id" | "createdAt" | "updatedAt" | "proofUrl" | "rejectionReason" | "verifiedAt">),
              id: this.nextPaymentId++,
              proofUrl: null,
              rejectionReason: null,
              verifiedAt: null,
              createdAt: now,
              updatedAt: now,
            };
            this.payments.push(payment);
            return [payment];
          }
          const booking: FakeBooking = {
            ...(values as Omit<FakeBooking, "id" | "createdAt" | "paymentProofUrl">),
            id: this.nextBookingId++,
            createdAt: new Date(),
            paymentProofUrl: null,
          };
          this.bookings.push(booking);
          return [booking];
        },
      }),
    };
  }

  update() {
    return {
      set: (values: Partial<FakeBooking>) => ({
        where: (condition: unknown) => ({
          returning: async () => {
            const params = this.sqlParams(condition);
            const booking = this.bookings.find(
              (item) =>
                item.id === params[0] &&
                item.userId === params[1] &&
                item.status === params[2],
            );
            if (!booking) return [];
            Object.assign(booking, values);
            return [booking];
          },
        }),
      }),
    };
  }

  async executeSelect(query: FakeSelect, _selection: unknown): Promise<any[]> {
    const sql = query.condition
      ? this.dialect.sqlToQuery(query.condition as never).sql
      : "";
    const params = query.condition ? this.sqlParams(query.condition) : [];

    if (query.table === courtsTable) {
      return this.courts.filter((court) => court.id === params[0]);
    }
    if (query.table === venuesTable) {
      if (sql.includes('"owner_id"')) {
        return this.venues.filter((venue) => venue.ownerId === params[0]);
      }
      return this.venues.filter((venue) => venue.id === params[0]);
    }
    if (query.table === paymentsTable) {
      return this.payments.filter((payment) => payment.bookingId === params[0]);
    }
    if (query.table !== bookingsTable) return [];

    let bookings = this.bookings;
    if (query.joins.length > 0) {
      if (sql.includes('"venues"."owner_id"')) {
        bookings = bookings.filter(
          (booking) =>
            this.venues.find((venue) => venue.id === booking.venueId)?.ownerId ===
            params[0],
        );
      } else if (sql.includes('"bookings"."user_id"')) {
        bookings = bookings.filter((booking) => booking.userId === params[0]);
      }
      return bookings.map((booking) => this.withRelations(booking));
    }

    if (
      sql.includes('"bookings"."venue_id"') &&
      sql.includes('"bookings"."booking_date"')
    ) {
      return bookings.filter(
        (booking) =>
          booking.venueId === params[0] &&
          booking.bookingDate === params[1] &&
          (booking.status === "pending" || booking.status === "paid"),
      );
    }
    return bookings.filter(
      (booking) => booking.id === params[0] && booking.userId === params[1],
    );
  }

  asDrizzle() {
    return this as unknown as typeof db;
  }

  private sqlParams(condition: unknown) {
    return this.dialect.sqlToQuery(condition as never).params;
  }

  private withRelations(booking: FakeBooking) {
    const venue = this.venues.find((item) => item.id === booking.venueId)!;
    const court = this.courts.find((item) => item.id === booking.courtId);
    const user = this.users.find((item) => item.id === booking.userId)!;
    return {
      ...booking,
      user: { id: user.id, username: user.username },
      venue: { id: venue.id, name: venue.name, address: venue.address },
      court: court
        ? { id: court.id, name: court.name, sportType: court.sportType }
        : null,
    };
  }
}

const dateOffset = (days: number) => {
  const date = new Date();
  date.setDate(date.getDate() + days);
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
};

const makeRequest = (
  id: number,
  role: "user" | "owner" | "community" | "admin",
  options: {
    params?: Record<string, string>;
    body?: Record<string, unknown>;
  } = {},
) =>
  ({
    user: {
      id,
      username: `user-${id}`,
      email: `user-${id}@example.com`,
      role,
    },
    params: options.params ?? {},
    body: options.body ?? {},
  }) as AuthRequest;

const makeResponse = () => {
  const response = {
    statusCode: 200,
    body: undefined as unknown,
    status(code: number) {
      this.statusCode = code;
      return this;
    },
    json(body: unknown) {
      this.body = body;
      return this;
    },
  };
  return response as unknown as Response & typeof response;
};

const makeBooking = (
  overrides: Partial<FakeBooking> = {},
): FakeBooking => ({
  id: 1,
  userId: 1,
  venueId: 100,
  courtId: 10,
  bookingDate: dateOffset(1),
  startHour: 10,
  durationHours: 1,
  totalPrice: 120000,
  status: "pending",
  paymentProofUrl: null,
  createdAt: new Date(),
  ...overrides,
});

const createRequest = (
  database: FakeBookingDatabase,
  body: Record<string, unknown>,
  userId = 1,
) => {
  const response = makeResponse();
  const controller = new BookingController(database.asDrizzle());
  return controller.create(
    makeRequest(userId, "user", { body }),
    response,
  ).then(() => response);
};

const validCreateBody = (overrides: Record<string, unknown> = {}) => ({
  court_id: 10,
  booking_date: dateOffset(1),
  start_hour: 10,
  duration_hours: 2,
  payment_method: "bank_transfer",
  ...overrides,
});

test("User can create a pending Booking with server-derived user and price", async () => {
  const database = new FakeBookingDatabase();
  const response = await createRequest(
    database,
    validCreateBody({ user_id: 2 }),
  );

  assert.equal(response.statusCode, 400);
  assert.equal(database.bookings.length, 0);

  const success = await createRequest(database, validCreateBody());
  assert.equal(success.statusCode, 201);
  assert.equal(database.bookings.length, 1);
  assert.equal(database.bookings[0].userId, 1);
  assert.equal(database.bookings[0].totalPrice, 240000);
  assert.equal(database.bookings[0].status, "pending");
  assert.equal(database.payments.length, 1);
  assert.equal(database.payments[0].bookingId, database.bookings[0].id);
  assert.equal(database.payments[0].amount, database.bookings[0].totalPrice);
  assert.equal(database.payments[0].paymentMethod, "bank_transfer");
  assert.equal(database.payments[0].status, "pending");
  assert.match(database.payments[0].transactionNumber, /^COURT-/);
  assert.ok(database.lockRequests.includes(venuesTable));
  assert.ok(database.lockRequests.includes(courtsTable));
});

test("Booking is rolled back when Payment creation fails", async () => {
  const database = new FakeBookingDatabase();
  database.failPaymentInsert = true;
  const response = await createRequest(database, validCreateBody());

  assert.equal(response.statusCode, 500);
  assert.equal(database.bookings.length, 0);
  assert.equal(database.payments.length, 0);
});

test("Create Booking rejects unauthenticated and non-User roles", async () => {
  const database = new FakeBookingDatabase();
  const controller = new BookingController(database.asDrizzle());

  const anonymousResponse = makeResponse();
  await controller.create(
    ({ body: validCreateBody() } as unknown) as AuthRequest,
    anonymousResponse,
  );
  assert.equal(anonymousResponse.statusCode, 401);

  const ownerResponse = makeResponse();
  await controller.create(
    makeRequest(50, "owner", { body: validCreateBody() }),
    ownerResponse,
  );
  assert.equal(ownerResponse.statusCode, 403);
});

test("Create Booking rejects missing, inactive, or orphaned Courts/Venues", async () => {
  const missingDatabase = new FakeBookingDatabase();
  const missing = await createRequest(
    missingDatabase,
    validCreateBody({ court_id: 999 }),
  );
  assert.equal(missing.statusCode, 404);

  const inactiveDatabase = new FakeBookingDatabase();
  inactiveDatabase.courts[0].status = "inactive";
  const inactive = await createRequest(inactiveDatabase, validCreateBody());
  assert.equal(inactive.statusCode, 409);

  const venueDatabase = new FakeBookingDatabase();
  venueDatabase.courts[0].venueId = 999;
  const missingVenue = await createRequest(venueDatabase, validCreateBody());
  assert.equal(missingVenue.statusCode, 404);
});

test("Create Booking rejects past dates and times outside Venue hours", async () => {
  const database = new FakeBookingDatabase();
  const pastDate = await createRequest(
    database,
    validCreateBody({ booking_date: dateOffset(-1) }),
  );
  assert.equal(pastDate.statusCode, 400);

  const outsideHours = await createRequest(
    database,
    validCreateBody({ start_hour: 21, duration_hours: 2 }),
  );
  assert.equal(outsideHours.statusCode, 400);
});

test("pending and paid overlap; cancelled Bookings do not block a slot", async () => {
  for (const status of ["pending", "paid"] as const) {
    const database = new FakeBookingDatabase();
    database.bookings.push(
      makeBooking({ startHour: 9, durationHours: 2, status }),
    );
    const response = await createRequest(database, validCreateBody());
    assert.equal(response.statusCode, 409);
    assert.equal(database.bookings.length, 1);
  }

  const cancelledDatabase = new FakeBookingDatabase();
  cancelledDatabase.bookings.push(
    makeBooking({ startHour: 9, durationHours: 2, status: "cancelled" }),
  );
  const allowed = await createRequest(cancelledDatabase, validCreateBody());
  assert.equal(allowed.statusCode, 201);
});

test("legacy unassigned Booking conflicts venue-wide, but another Court does not", async () => {
  const legacyDatabase = new FakeBookingDatabase();
  legacyDatabase.bookings.push(makeBooking({ courtId: null }));
  const legacyConflict = await createRequest(
    legacyDatabase,
    validCreateBody({ court_id: 11 }),
  );
  assert.equal(legacyConflict.statusCode, 409);

  const otherCourtDatabase = new FakeBookingDatabase();
  otherCourtDatabase.bookings.push(makeBooking({ courtId: 11 }));
  const separateCourt = await createRequest(
    otherCourtDatabase,
    validCreateBody(),
  );
  assert.equal(separateCourt.statusCode, 201);
});

test("concurrent Create Booking requests serialize on Venue and Court locks", async () => {
  const database = new FakeBookingDatabase();
  const responses = await Promise.all([
    createRequest(database, validCreateBody()),
    createRequest(database, validCreateBody()),
  ]);

  assert.deepEqual(
    responses.map((response) => response.statusCode).sort(),
    [201, 409],
  );
  assert.equal(database.bookings.length, 1);
  assert.ok(database.lockRequests.includes(venuesTable));
  assert.ok(database.lockRequests.includes(courtsTable));
});

test("User history and cancellation are scoped to the authenticated User", async () => {
  const database = new FakeBookingDatabase();
  database.bookings.push(
    makeBooking({ id: 1, userId: 1 }),
    makeBooking({ id: 2, userId: 2, startHour: 12 }),
  );
  const controller = new BookingController(database.asDrizzle());

  const historyResponse = makeResponse();
  await controller.getMine(makeRequest(1, "user"), historyResponse);
  const history = (historyResponse.body as { data: { bookings: FakeBooking[] } })
    .data.bookings;
  assert.deepEqual(history.map((booking) => booking.id), [1]);

  const otherBookingResponse = makeResponse();
  await controller.cancel(
    makeRequest(1, "user", { params: { id: "2" } }),
    otherBookingResponse,
  );
  assert.equal(otherBookingResponse.statusCode, 404);
  assert.equal(database.bookings[1].status, "pending");

  const ownCancelResponse = makeResponse();
  await controller.cancel(
    makeRequest(1, "user", { params: { id: "1" } }),
    ownCancelResponse,
  );
  assert.equal(ownCancelResponse.statusCode, 200);
  assert.equal(database.bookings[0].status, "cancelled");
});

test("cancellation only allows pending Booking and cannot repeat", async () => {
  const database = new FakeBookingDatabase();
  database.bookings.push(
    makeBooking({ id: 1, status: "cancelled" }),
    makeBooking({ id: 2, status: "paid" }),
  );
  const controller = new BookingController(database.asDrizzle());

  for (const id of ["1", "2"]) {
    const response = makeResponse();
    await controller.cancel(
      makeRequest(1, "user", { params: { id } }),
      response,
    );
    assert.equal(response.statusCode, 409);
  }
  assert.deepEqual(
    database.bookings.map((booking) => booking.status),
    ["cancelled", "paid"],
  );
});

test("Owner booking list only returns bookings from their Venue", async () => {
  const database = new FakeBookingDatabase();
  database.bookings.push(
    makeBooking({ id: 1, venueId: 100 }),
    makeBooking({ id: 2, venueId: 200, courtId: 20 }),
  );
  const controller = new BookingController(database.asDrizzle());
  const response = makeResponse();

  await controller.getOwnerBookings(makeRequest(50, "owner"), response);

  const bookings = (response.body as { data: { bookings: FakeBooking[] } }).data
    .bookings;
  assert.deepEqual(bookings.map((booking) => booking.id), [1]);
});

test("Booking role middleware rejects anonymous and wrong-role requests", () => {
  const anonymousResponse = makeResponse();
  let userNextCalled = false;
  requireUser(
    ({} as unknown) as AuthRequest,
    anonymousResponse,
    () => {
      userNextCalled = true;
    },
  );
  assert.equal(anonymousResponse.statusCode, 401);
  assert.equal(userNextCalled, false);

  const ownerResponse = makeResponse();
  let ownerNextCalled = false;
  requireOwner(
    makeRequest(50, "user"),
    ownerResponse,
    () => {
      ownerNextCalled = true;
    },
  );
  assert.equal(ownerResponse.statusCode, 403);
  assert.equal(ownerNextCalled, false);
});
