-- Table definitions as stored in sqlite_schema by a fresh v2 install.
CREATE TABLE "pets" ("id" INTEGER PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL CHECK (length(trim(name)) > 0), "species" TEXT NOT NULL CHECK (species IN ('dog', 'cat', 'other')), "other_species" TEXT, "breed" TEXT, "sex" TEXT CHECK (sex IS NULL OR sex IN ('male', 'female')), "birth_date" TEXT CHECK (birth_date IS NULL OR birth_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), "photo_jpeg" BLOB, "thumbnail_jpeg" BLOB, CHECK((species = 'other' AND other_species IS NOT NULL AND length(trim(other_species)) > 0)OR(species != 'other' AND other_species IS NULL)), CHECK((photo_jpeg IS NULL AND thumbnail_jpeg IS NULL)OR(typeof(photo_jpeg) = 'blob' AND typeof(thumbnail_jpeg) = 'blob' AND length(photo_jpeg) > 0 AND length(thumbnail_jpeg) > 0)));
CREATE TABLE "storage_probe" ("id" INTEGER PRIMARY KEY CHECK (id = 1), "probe_bit" INTEGER NOT NULL CHECK (probe_bit IN (0, 1)));
CREATE TABLE "appearance_preference" ("id" INTEGER PRIMARY KEY CHECK (id = 1), "mode" TEXT NOT NULL, "updated_at_utc_ms" INTEGER NOT NULL);
INSERT INTO storage_probe (id, probe_bit) VALUES (1, 0);
PRAGMA user_version = 2;
