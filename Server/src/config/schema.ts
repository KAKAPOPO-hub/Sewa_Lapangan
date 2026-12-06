import {
  pgTable,
  pgEnum,
  serial,
  integer,
  varchar,
  text,
  timestamp,
  date,
  time,
  boolean,
  smallint,
  uniqueIndex,
  index,
} from "drizzle-orm/pg-core";
import { relations } from "drizzle-orm";

export const userRoleEnum = pgEnum("user_role", ["user", "owner", "community"]);
export const bookingStatusEnum = pgEnum("booking_status", [
  "pending",
  "paid",
  "cancelled",
]);
export const paymentMethodEnum = pgEnum("payment_method", [
  "bank_transfer",
  "e_wallet",
  "qris",
]);
export const paymentStatusEnum = pgEnum("payment_status", [
  "pending",
  "success",
  "failed",
]);
export const participantStatusEnum = pgEnum("participant_status", [
  "joined",
  "cancelled",
]);
export const courtStatusEnum = pgEnum("court_status", ["active", "inactive"]);

// 1. USERS
export const usersTable = pgTable("users", {
  id: serial("id").primaryKey(),
  username: varchar("username", { length: 50 }).notNull(),
  email: varchar("email", { length: 100 }).notNull().unique(),
  password: varchar("password", { length: 255 }).notNull(),
  role: userRoleEnum("role").notNull().default("user"),
  createdAt: timestamp("created_at").defaultNow().notNull(),
});

// 2. VENUES / LAPANGAN
export const venuesTable = pgTable(
  "venues",
  {
    id: serial("id").primaryKey(),
    ownerId: integer("owner_id")
      .notNull()
      .references(() => usersTable.id, { onDelete: "cascade" }),
    name: varchar("name", { length: 120 }).notNull(),
    category: varchar("category", { length: 50 }).notNull(), // futsal, badminton, mini_soccer, basket, dll
    address: text("address").notNull(),
    openHour: integer("open_hour").notNull().default(6), // misal 6 (06:00)
    closeHour: integer("close_hour").notNull().default(23), // misal 23 (23:00)
    imageUrl: text("image_url"),
    imagePublicId: text("image_public_id"),
    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (table) => [uniqueIndex("venues_owner_id_unique").on(table.ownerId)],
);

// 3. COURTS
export const courtsTable = pgTable(
  "courts",
  {
    id: serial("id").primaryKey(),
    venueId: integer("venue_id")
      .notNull()
      .references(() => venuesTable.id, { onDelete: "cascade" }),
      imageUrl: varchar("image_url", { length: 255 }),
    name: varchar("name", { length: 120 }).notNull(),
    sportType: varchar("sport_type", { length: 50 }).notNull(),
    description: text("description"),
    pricePerHour: integer("price_per_hour").notNull(),
    status: courtStatusEnum("status").notNull().default("active"),
    createdAt: timestamp("created_at").defaultNow().notNull(),
    updatedAt: timestamp("updated_at").defaultNow().notNull(),
  },
  (table) => [index("courts_venue_id_idx").on(table.venueId)],
);

// 4. COURT SCHEDULES
export const courtSchedulesTable = pgTable(
  "court_schedules",
  {
    id: serial("id").primaryKey(),
    courtId: integer("court_id")
      .notNull()
      .references(() => courtsTable.id, { onDelete: "cascade" }),
    dayOfWeek: smallint("day_of_week").notNull(),
    isOpen: boolean("is_open").notNull().default(true),
    openTime: time("open_time"),
    closeTime: time("close_time"),
    createdAt: timestamp("created_at").defaultNow().notNull(),
    updatedAt: timestamp("updated_at").defaultNow().notNull(),
  },
  (table) => [
    uniqueIndex("court_schedules_court_day_unique").on(
      table.courtId,
      table.dayOfWeek,
    ),
  ],
);

// 5. BOOKINGS
export const bookingsTable = pgTable(
  "bookings",
  {
    id: serial("id").primaryKey(),
    userId: integer("user_id")
      .notNull()
      .references(() => usersTable.id, { onDelete: "cascade" }),
    venueId: integer("venue_id")
      .notNull()
      .references(() => venuesTable.id, { onDelete: "cascade" }),
    courtId: integer("court_id").references(() => courtsTable.id, {
      onDelete: "set null",
    }),
    bookingDate: date("booking_date").notNull(), // format YYYY-MM-DD
    startHour: integer("start_hour").notNull(), // misal 19 (19:00)
    durationHours: integer("duration_hours").notNull().default(1),
    totalPrice: integer("total_price").notNull(),
    status: bookingStatusEnum("status").notNull().default("pending"),
    paymentProofUrl: text("payment_proof_url"),
    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (table) => [
    index("bookings_court_date_idx").on(table.courtId, table.bookingDate),
  ],
);

export const paymentsTable = pgTable(
  "payments",
  {
    id: serial("id").primaryKey(),
    bookingId: integer("booking_id")
      .notNull()
      .references(() => bookingsTable.id, { onDelete: "cascade" })
      .unique(),
    paymentMethod: paymentMethodEnum("payment_method").notNull(),
    amount: integer("amount").notNull(),
    proofUrl: text("proof_url"),
    status: paymentStatusEnum("status").notNull().default("pending"),
    transactionNumber: varchar("transaction_number", { length: 64 })
      .notNull()
      .unique(),
    verificationRequestedAt: timestamp("verification_requested_at"),
    rejectionReason: text("rejection_reason"),
    verifiedAt: timestamp("verified_at"),
    createdAt: timestamp("created_at").defaultNow().notNull(),
    updatedAt: timestamp("updated_at").defaultNow().notNull(),
  },
  (table) => [index("payments_status_idx").on(table.status)],
);

export const bookingsRelations = relations(bookingsTable, ({ one }) => ({
  payment: one(paymentsTable),
}));

export const paymentsRelations = relations(paymentsTable, ({ one }) => ({
  booking: one(bookingsTable, {
    fields: [paymentsTable.bookingId],
    references: [bookingsTable.id],
  }),
}));

// 6. FUN GAMES (Dikelola Komunitas)
export const funGamesTable = pgTable("fun_games", {
  id: serial("id").primaryKey(),
  communityId: integer("community_id")
    .notNull()
    .references(() => usersTable.id, { onDelete: "cascade" }),
  venueId: integer("venue_id").references(() => venuesTable.id, {
    onDelete: "set null",
  }),
  title: varchar("title", { length: 120 }).notNull(),
  category: varchar("category", { length: 50 }).notNull(),
  playDate: date("play_date").notNull(),
  startHour: integer("start_hour").notNull(),
  maxPlayers: integer("max_players").notNull(),
  feePerPerson: integer("fee_per_person").notNull().default(0),
  createdAt: timestamp("created_at").defaultNow().notNull(),
});

// 7. PESERTA FUN GAME
export const funGameParticipantsTable = pgTable("fun_game_participants", {
  id: serial("id").primaryKey(),
  funGameId: integer("fun_game_id")
    .notNull()
    .references(() => funGamesTable.id, { onDelete: "cascade" }),
  userId: integer("user_id")
    .notNull()
    .references(() => usersTable.id, { onDelete: "cascade" }),
  status: participantStatusEnum("status").notNull().default("joined"),
  joinedAt: timestamp("joined_at").defaultNow().notNull(),
});

// 8. CHAT MESSAGES (Group Chat per Fun Game)
export const chatMessagesTable = pgTable("chat_messages", {
  id: serial("id").primaryKey(),
  funGameId: integer("fun_game_id")
    .notNull()
    .references(() => funGamesTable.id, { onDelete: "cascade" }),
  senderId: integer("sender_id")
    .notNull()
    .references(() => usersTable.id, { onDelete: "cascade" }),
  message: text("message").notNull(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
});