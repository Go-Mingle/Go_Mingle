-- Bookings are paid in full upfront and held in escrow; one booking policy for every restaurant.
ALTER TABLE "bookings" ADD COLUMN "amount_pkr" double precision DEFAULT 0 NOT NULL;--> statement-breakpoint
UPDATE "bookings" SET "amount_pkr" = COALESCE("bill_pkr", "seat_price_pkr" * "seats");--> statement-breakpoint
ALTER TABLE "bookings" ADD COLUMN "confirmed_at" text;--> statement-breakpoint
ALTER TABLE "bookings" ADD COLUMN "cancelled_at" text;--> statement-breakpoint
ALTER TABLE "bookings" ADD COLUMN "cancelled_by" text;--> statement-breakpoint
ALTER TABLE "bookings" DROP COLUMN "bill_pkr";--> statement-breakpoint
ALTER TABLE "bookings" DROP COLUMN "bill_hold_id";--> statement-breakpoint
ALTER TABLE "bookings" DROP COLUMN "attendance";--> statement-breakpoint
ALTER TABLE "bookings" DROP COLUMN "arrived_seats";--> statement-breakpoint
ALTER TABLE "bookings" DROP COLUMN "empty_seats";--> statement-breakpoint
ALTER TABLE "bookings" DROP COLUMN "penalty_per_seat_pkr";--> statement-breakpoint
ALTER TABLE "bookings" DROP COLUMN "cancellation_window_hours";--> statement-breakpoint
ALTER TABLE "bookings" DROP COLUMN "penalty_charged_pkr";--> statement-breakpoint
ALTER TABLE "bookings" DROP COLUMN "penalty_status";--> statement-breakpoint
ALTER TABLE "bookings" DROP COLUMN "escrow_hold_id";--> statement-breakpoint
ALTER TABLE "bookings" DROP COLUMN "checked_in_by";--> statement-breakpoint
ALTER TABLE "restaurants" DROP COLUMN "no_show_penalty_per_seat_pkr";--> statement-breakpoint
ALTER TABLE "restaurants" DROP COLUMN "cancellation_window_hours";--> statement-breakpoint
DELETE FROM "email_templates" WHERE "key" = 'mingler_no_show_penalty';--> statement-breakpoint
-- Minglers, managed from the Admin Panel until the Mingler app signs them up itself.
CREATE TABLE "minglers" (
	"id" text PRIMARY KEY NOT NULL,
	"seq" serial NOT NULL,
	"full_name" text NOT NULL,
	"email" text NOT NULL,
	"phone" text NOT NULL,
	"date_of_birth" text,
	"gender" text,
	"city" text,
	"area" text,
	"interest_ids" jsonb DEFAULT '[]'::jsonb NOT NULL,
	"restrictions" jsonb DEFAULT '[]'::jsonb NOT NULL,
	"favourite_cuisines" jsonb DEFAULT '[]'::jsonb NOT NULL,
	"about" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"preferences" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"is_pro_mingler" boolean DEFAULT false NOT NULL,
	"pro_mingler_since" text,
	"loyalty_points" integer DEFAULT 0 NOT NULL,
	"avatar_color" text DEFAULT '#FF6F5A' NOT NULL,
	"status" text DEFAULT 'ACTIVE' NOT NULL,
	"suspended_at" text,
	"suspended_reason" text,
	"deleted_at" text,
	"created_by" text NOT NULL,
	"created_at" text NOT NULL,
	"updated_at" text NOT NULL
);--> statement-breakpoint
CREATE UNIQUE INDEX "minglers_email_live" ON "minglers" USING btree ("email") WHERE "minglers"."status" <> 'DELETED';--> statement-breakpoint
CREATE UNIQUE INDEX "minglers_phone_live" ON "minglers" USING btree ("phone") WHERE "minglers"."status" <> 'DELETED';
