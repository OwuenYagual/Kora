-- Table definitions as stored in sqlite_schema by the v1 Drift migration.
CREATE TABLE "storage_probe" ("id" INTEGER PRIMARY KEY CHECK (id = 1), "probe_bit" INTEGER NOT NULL CHECK (probe_bit IN (0, 1)));
CREATE TABLE "appearance_preference" ("id" INTEGER PRIMARY KEY CHECK (id = 1), "mode" TEXT NOT NULL, "updated_at_utc_ms" INTEGER NOT NULL);
CREATE TABLE "initial_registry_state" ("id" INTEGER PRIMARY KEY CHECK (id = 1), "state" TEXT NOT NULL CHECK (state = 'empty'));
INSERT INTO storage_probe (id, probe_bit) VALUES (1, 0);
INSERT INTO initial_registry_state (id, state) VALUES (1, 'empty');
PRAGMA user_version = 1;
