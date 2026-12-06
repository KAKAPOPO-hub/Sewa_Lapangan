CREATE TYPE "public"."court_status" AS ENUM('active', 'inactive');--> statement-breakpoint
CREATE TABLE "court_schedules" (
	"id" serial PRIMARY KEY NOT NULL,
	"court_id" integer NOT NULL,
	"day_of_week" smallint NOT NULL,
	"is_open" boolean DEFAULT true NOT NULL,
	"open_time" time,
	"close_time" time,
	"created_at" timestamp DEFAULT now() NOT NULL,
	"updated_at" timestamp DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "courts" (
	"id" serial PRIMARY KEY NOT NULL,
	"venue_id" integer NOT NULL,
	"name" varchar(120) NOT NULL,
	"sport_type" varchar(50) NOT NULL,
	"description" text,
	"price_per_hour" integer NOT NULL,
	"status" "court_status" DEFAULT 'active' NOT NULL,
	"created_at" timestamp DEFAULT now() NOT NULL,
	"updated_at" timestamp DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "court_schedules" ADD CONSTRAINT "court_schedules_court_id_courts_id_fk" FOREIGN KEY ("court_id") REFERENCES "public"."courts"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "courts" ADD CONSTRAINT "courts_venue_id_venues_id_fk" FOREIGN KEY ("venue_id") REFERENCES "public"."venues"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "court_schedules_court_day_unique" ON "court_schedules" USING btree ("court_id","day_of_week");--> statement-breakpoint
CREATE INDEX "courts_venue_id_idx" ON "courts" USING btree ("venue_id");