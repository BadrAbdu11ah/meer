BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "google_account_merge_request" (
    "id" bigserial PRIMARY KEY,
    "requestTokenHash" text NOT NULL,
    "userToKeepId" uuid NOT NULL,
    "userToRemoveId" uuid NOT NULL,
    "googleUserIdentifierHash" text NOT NULL,
    "expiresAt" timestamp without time zone NOT NULL,
    "createdAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "google_account_merge_request_token_hash_unique_idx" ON "google_account_merge_request" USING btree ("requestTokenHash");
CREATE INDEX "google_account_merge_request_secondary_expiry_idx" ON "google_account_merge_request" USING btree ("userToRemoveId", "expiresAt");
CREATE INDEX "google_account_merge_request_primary_expiry_idx" ON "google_account_merge_request" USING btree ("userToKeepId", "expiresAt");
CREATE INDEX "google_account_merge_request_expiry_idx" ON "google_account_merge_request" USING btree ("expiresAt");


--
-- MIGRATION VERSION FOR meer
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('meer', '20261225211403970-google-account-merge-request', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261225211403970-google-account-merge-request', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_idp
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_idp', '20260924105404509', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260924105404509', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth', '20260824182343939', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182343939', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_core
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_core', '20260924105232991', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260924105232991', "timestamp" = now();


COMMIT;
