-- BatchLens plant data model (SQLite dialect; ports directly to Postgres).
-- Every exception is explained by a path through these tables, and every
-- impacted batch is found by walking the same links backwards.

CREATE TABLE product (
  id   TEXT PRIMARY KEY,
  name TEXT NOT NULL
);

CREATE TABLE batch (
  id              TEXT PRIMARY KEY,
  product_id      TEXT NOT NULL REFERENCES product(id),
  status          TEXT NOT NULL,          -- in_process | in_review | released | on_hold
  manufactured_on DATE
);

CREATE TABLE equipment (
  id       TEXT PRIMARY KEY,
  name     TEXT NOT NULL,
  location TEXT
);

CREATE TABLE instrument (
  id              TEXT PRIMARY KEY,
  equipment_id    TEXT NOT NULL REFERENCES equipment(id),
  measures        TEXT NOT NULL,
  calibration_due DATE NOT NULL,
  gmp_critical    INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE material_lot (
  id          TEXT PRIMARY KEY,
  material    TEXT NOT NULL,
  retest_date DATE NOT NULL,
  erp_status  TEXT NOT NULL
);

CREATE TABLE operator (
  id   TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  role TEXT
);

CREATE TABLE sop (
  id           TEXT PRIMARY KEY,
  title        TEXT NOT NULL,
  current_rev  INTEGER NOT NULL,
  effective_on DATE NOT NULL
);

CREATE TABLE training (
  operator_id  TEXT NOT NULL REFERENCES operator(id),
  sop_id       TEXT NOT NULL REFERENCES sop(id),
  rev          INTEGER NOT NULL,
  completed_on DATE NOT NULL,
  PRIMARY KEY (operator_id, sop_id, rev)
);

-- Which equipment and material lots each batch used, and when.
CREATE TABLE equipment_use (
  batch_id     TEXT NOT NULL REFERENCES batch(id),
  equipment_id TEXT NOT NULL REFERENCES equipment(id),
  used_on      DATE NOT NULL
);

CREATE TABLE lot_use (
  batch_id TEXT NOT NULL REFERENCES batch(id),
  lot_id   TEXT NOT NULL REFERENCES material_lot(id),
  qty_kg   REAL NOT NULL,
  used_on  DATE NOT NULL
);

-- One row per batch record entry.
CREATE TABLE entry (
  batch_id           TEXT NOT NULL REFERENCES batch(id),
  ref                TEXT NOT NULL,       -- e.g. '3.2'
  parameter          TEXT NOT NULL,
  value_num          REAL,                -- numeric readings
  value_text         TEXT,                -- lots, 'Done', 'Complies'
  unit               TEXT,
  lo                 REAL,                -- limits from the master batch record
  hi                 REAL,
  recorded_by        TEXT REFERENCES operator(id),
  verified_by        TEXT REFERENCES operator(id),
  recorded_on        DATE NOT NULL,
  equipment_id       TEXT REFERENCES equipment(id),
  instrument_id      TEXT REFERENCES instrument(id),
  lot_id             TEXT REFERENCES material_lot(id),
  sop_id             TEXT REFERENCES sop(id),
  needs_verification INTEGER NOT NULL DEFAULT 1,
  PRIMARY KEY (batch_id, ref)
);
