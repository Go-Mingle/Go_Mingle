CREATE TABLE "sms_log" (
	"id" serial PRIMARY KEY NOT NULL,
	"purpose" text NOT NULL,
	"to_phone" text NOT NULL,
	"status" text NOT NULL,
	"provider" text NOT NULL,
	"error" text,
	"created_at" text NOT NULL
);
--> statement-breakpoint
ALTER TABLE "minglers" ALTER COLUMN "email" DROP NOT NULL;--> statement-breakpoint
ALTER TABLE "minglers" ALTER COLUMN "phone" DROP NOT NULL;--> statement-breakpoint
ALTER TABLE "minglers" ADD COLUMN "photo_id" text;--> statement-breakpoint
ALTER TABLE "minglers" ADD COLUMN "last_sign_in_at" text;--> statement-breakpoint
CREATE INDEX "sms_log_phone_created" ON "sms_log" USING btree ("to_phone","created_at");--> statement-breakpoint
-- Every account keeps at least one way to sign in.
ALTER TABLE "minglers" ADD CONSTRAINT "minglers_has_contact" CHECK ("email" IS NOT NULL OR "phone" IS NOT NULL);
