import assert from "node:assert/strict";
import test from "node:test";
import { getTableConfig, PgDialect } from "drizzle-orm/pg-core";
import { VenueController } from "./venue.controller";
import type { AuthRequest } from "../middleware/auth.middleware";
import { requireOwner } from "../middleware/auth.middleware";
import type { Response } from "express";
import { venuesTable } from "../config/schema";
import type { db } from "../config/db";

type Venue = {
  id: number;
  ownerId: number;
  name: string;
  category: string;
  address: string;
  openHour: number;
  closeHour: number;
  imageUrl: string | null;
  imagePublicId: string | null;
  createdAt: Date;
};

class FakeVenueDatabase {
  venue: Venue | undefined;
  updateCondition: unknown;
  deleteCondition: unknown;
  updatedValues: Record<string, unknown> | undefined;
  selectBarrier: (() => Promise<void>) | undefined;
  selectCount = 0;
  private releaseSelectBarrier: (() => void) | undefined;
  private readonly dialect = new PgDialect();

  query = {
    venuesTable: {
      findFirst: async () => this.venue,
    },
  };

  select() {
    return {
      from: (_table: typeof venuesTable) => ({
        where: (_condition: unknown) => ({
          limit: async () => {
            if (this.selectBarrier) {
              this.selectCount += 1;
              if (this.selectCount === 2) {
                this.releaseSelectBarrier?.();
              }
              await this.selectBarrier();
            }
            return this.venue ? [this.venue] : [];
          },
        }),
      }),
    };
  }

  insert() {
    return {
      values: (values: Record<string, unknown>) => ({
        returning: async () => {
          if (this.venue?.ownerId === values.ownerId) {
            throw {
              code: "23505",
              constraint: "venues_owner_id_unique",
            };
          }
          this.venue = {
            id: 5,
            ownerId: values.ownerId as number,
            name: values.name as string,
            category: values.category as string,
            address: values.address as string,
            openHour: values.openHour as number,
            closeHour: values.closeHour as number,
            imageUrl: null,
            imagePublicId: null,
            createdAt: new Date(),
          };
          return [this.venue];
        },
      }),
    };
  }

  update() {
    return {
      set: (values: Record<string, unknown>) => ({
        where: (condition: unknown) => {
          this.updateCondition = condition;
          this.updatedValues = values;
          return {
            returning: async () => {
              if (!this.venue) return [];
              const sql = this.dialect.sqlToQuery(condition as never);
              if (
                !sql.params.includes(this.venue.id) ||
                !sql.params.includes(this.venue.ownerId)
              ) {
                return [];
              }
              this.venue = { ...this.venue, ...values };
              return [this.venue];
            },
          };
        },
      }),
    };
  }

  delete() {
    return {
      where: (condition: unknown) => {
        this.deleteCondition = condition;
        return {
          returning: async () => {
            if (!this.venue) return [];
            const sql = this.dialect.sqlToQuery(condition as never);
            if (
              !sql.params.includes(this.venue.id) ||
              !sql.params.includes(this.venue.ownerId)
            ) {
              return [];
            }
            const deleted = this.venue;
            this.venue = undefined;
            return [deleted];
          },
        };
      },
    };
  }

  waitForConcurrentSelects() {
    const barrier = new Promise<void>((resolve) => {
      this.releaseSelectBarrier = resolve;
    });
    this.selectBarrier = () => barrier;
  }

  asDrizzle() {
    return this as unknown as typeof db;
  }
}

const makeVenue = (ownerId: number): Venue => ({
  id: 5,
  ownerId,
  name: "Venue Central",
  category: "futsal",
  address: "Jl. Merdeka",
  openHour: 6,
  closeHour: 23,
  imageUrl: null,
  imagePublicId: null,
  createdAt: new Date(),
});

const makeRequest = (
  ownerId: number,
  options: {
    role?: "user" | "owner";
    params?: Record<string, string>;
    body?: Record<string, unknown>;
  } = {},
) =>
  ({
    user: {
      id: ownerId,
      username: "test",
      email: "test@example.com",
      role: options.role ?? "owner",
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

test("owner venue endpoint returns the current owner's venue or null", async () => {
  const database = new FakeVenueDatabase();
  const controller = new VenueController(database.asDrizzle());
  const response = makeResponse();

  database.venue = makeVenue(42);
  await controller.getMine(makeRequest(42), response);
  assert.equal(response.statusCode, 200);
  assert.deepEqual((response.body as { data: { venue: Venue } }).data.venue, database.venue);

  database.venue = undefined;
  const emptyResponse = makeResponse();
  await controller.getMine(makeRequest(42), emptyResponse);
  assert.equal(emptyResponse.statusCode, 200);
  assert.equal(
    (emptyResponse.body as { data: { venue: Venue | null } }).data.venue,
    null,
  );
});

test("venue schema declares the deployed Owner uniqueness constraint", () => {
  const ownerIndex = getTableConfig(venuesTable).indexes.find(
    (index) => index.config.name === "venues_owner_id_unique",
  );
  assert.ok(ownerIndex);
  assert.equal(ownerIndex.config.unique, true);
});

test("owner can create once; repeated create is rejected", async () => {
  const database = new FakeVenueDatabase();
  const controller = new VenueController(database.asDrizzle());
  const body = { name: "Venue Central", category: "futsal", address: "Jl. Merdeka" };

  const firstResponse = makeResponse();
  await controller.create(makeRequest(42, { body }), firstResponse);
  assert.equal(firstResponse.statusCode, 201);
  assert.equal(database.venue?.ownerId, 42);

  const secondResponse = makeResponse();
  await controller.create(makeRequest(42, { body }), secondResponse);
  assert.equal(secondResponse.statusCode, 409);
});

test("ownerId in the update body is ignored and update is owner-scoped", async () => {
  const database = new FakeVenueDatabase();
  database.venue = makeVenue(42);
  const controller = new VenueController(database.asDrizzle());
  const response = makeResponse();

  await controller.update(
    makeRequest(42, {
      params: { id: "5" },
      body: { name: "Updated venue", ownerId: 99 },
    }),
    response,
  );

  assert.equal(response.statusCode, 200);
  assert.equal(database.venue?.ownerId, 42);
  assert.deepEqual(database.updatedValues, { name: "Updated venue" });
  const sql = new PgDialect().sqlToQuery(database.updateCondition as never);
  assert.deepEqual(sql.params, [5, 42]);
});

test("another owner cannot update or delete a venue", async () => {
  const updateDatabase = new FakeVenueDatabase();
  updateDatabase.venue = makeVenue(99);
  const updateResponse = makeResponse();
  await new VenueController(updateDatabase.asDrizzle()).update(
    makeRequest(42, { params: { id: "5" }, body: { name: "Hijack" } }),
    updateResponse,
  );
  assert.equal(updateResponse.statusCode, 403);
  assert.equal(updateDatabase.updatedValues, undefined);
  assert.equal(updateDatabase.venue?.name, "Venue Central");

  const deleteDatabase = new FakeVenueDatabase();
  deleteDatabase.venue = makeVenue(99);
  const deleteResponse = makeResponse();
  await new VenueController(deleteDatabase.asDrizzle()).delete(
    makeRequest(42, { params: { id: "5" } }),
    deleteResponse,
  );
  assert.equal(deleteResponse.statusCode, 403);
  assert.equal(deleteDatabase.venue?.ownerId, 99);
});

test("owner-scoped delete filters by venue and JWT owner", async () => {
  const database = new FakeVenueDatabase();
  database.venue = makeVenue(42);
  const response = makeResponse();

  await new VenueController(database.asDrizzle()).delete(
    makeRequest(42, { params: { id: "5" } }),
    response,
  );

  assert.equal(response.statusCode, 200);
  const sql = new PgDialect().sqlToQuery(database.deleteCondition as never);
  assert.deepEqual(sql.params, [5, 42]);
});

test("non-owner role is rejected by owner authorization middleware", () => {
  const response = makeResponse();
  let nextCalled = false;
  requireOwner(
    makeRequest(7, { role: "user" }),
    response,
    () => {
      nextCalled = true;
    },
  );
  assert.equal(response.statusCode, 403);
  assert.equal(nextCalled, false);
});

test("concurrent venue creation relies on unique constraint and returns one conflict", async () => {
  const database = new FakeVenueDatabase();
  database.waitForConcurrentSelects();
  const controller = new VenueController(database.asDrizzle());
  const body = { name: "Venue Central", category: "futsal", address: "Jl. Merdeka" };

  const responses = [makeResponse(), makeResponse()];
  await Promise.all(
    responses.map((response) =>
      controller.create(makeRequest(42, { body }), response),
    ),
  );

  assert.deepEqual(
    responses.map((response) => response.statusCode).sort(),
    [201, 409],
  );
  assert.equal(database.venue?.ownerId, 42);
});
