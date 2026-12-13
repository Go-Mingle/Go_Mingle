CREATE TABLE "google_handoffs" (
	"state_hash" text PRIMARY KEY NOT NULL,
	"result" jsonb NOT NULL,
	"expires_at" bigint NOT NULL
);
