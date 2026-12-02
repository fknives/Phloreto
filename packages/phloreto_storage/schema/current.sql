-- Phloreto storage schema snapshot.
--
-- Generated from the Drift schema. Do not edit by hand;
-- run: dart run tool/dump_schema.dart

CREATE TABLE "faces" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "image_id" INTEGER NOT NULL REFERENCES images (id) ON DELETE CASCADE, "x1" REAL NOT NULL, "y1" REAL NOT NULL, "x2" REAL NOT NULL, "y2" REAL NOT NULL, "score" REAL NOT NULL, "embedding" BLOB NOT NULL CHECK (length(embedding) > 0 AND length(embedding) % 4 = 0), "person_id" INTEGER NULL REFERENCES persons (id) ON DELETE SET NULL, "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, CHECK (score >= 0.0 AND score <= 1.0), CHECK (x2 > x1 AND y2 > y1));

CREATE TABLE "images" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "relative_path" TEXT NOT NULL UNIQUE CHECK (relative_path <> '' AND relative_path NOT LIKE '/%'), "width" INTEGER NOT NULL, "height" INTEGER NOT NULL, "size_bytes" INTEGER NOT NULL, "mtime_ms" INTEGER NOT NULL, "processed_at" INTEGER NULL, "last_seen_at" INTEGER NOT NULL, "missing_at" INTEGER NULL, "error" TEXT NULL, CHECK (width > 0), CHECK (height > 0), CHECK (size_bytes >= 0));

CREATE TABLE "persons" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NULL, "avatar_face_id" INTEGER NULL, "is_pinned" INTEGER NOT NULL DEFAULT 0 CHECK ("is_pinned" IN (0, 1)), "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, CHECK (name IS NULL OR length(trim(name)) > 0));

CREATE TABLE "settings" ("id" INTEGER NOT NULL, "detector_model" TEXT NOT NULL, "detector_version" TEXT NOT NULL, "recognizer_model" TEXT NOT NULL, "recognizer_version" TEXT NOT NULL, "embedding_dim" INTEGER NOT NULL, "embedding_dtype" TEXT NOT NULL DEFAULT 'float32', "align_version" INTEGER NOT NULL, "cluster_algorithm" TEXT NOT NULL, "min_score" REAL NOT NULL, "nms_threshold" REAL NOT NULL, "max_distance" REAL NOT NULL, "min_faces" INTEGER NOT NULL, "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (id = 1), CHECK (embedding_dim > 0), CHECK (min_score >= 0.0 AND min_score <= 1.0), CHECK (nms_threshold >= 0.0 AND nms_threshold <= 1.0), CHECK (max_distance >= 0.0 AND max_distance <= 2.0), CHECK (min_faces >= 1));

CREATE INDEX faces_image_idx ON faces (image_id);

CREATE INDEX faces_person_idx ON faces (person_id);

CREATE INDEX persons_name_idx ON persons (name) WHERE name IS NOT NULL;

