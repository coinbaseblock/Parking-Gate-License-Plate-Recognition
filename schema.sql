-- ParkGate LPR — SQLite schema.
-- Bootstrap with: sqlite3 parking.db < schema.sql

PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;

-- 1. Whitelist (อนุญาตทะเบียน)
CREATE TABLE IF NOT EXISTS plates (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  plate        TEXT UNIQUE NOT NULL,
  vehicle_type TEXT NOT NULL CHECK (vehicle_type IN ('CUSTOMER','EMPLOYEE','RESIDENT')),
  owner        TEXT,
  phone        TEXT,
  email        TEXT,
  status       TEXT NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','BLOCKED','EXPIRED')),
  created_at   DATETIME DEFAULT CURRENT_TIMESTAMP,
  expires_at   DATETIME,
  notes        TEXT
);

-- 2. Parking sessions
CREATE TABLE IF NOT EXISTS parking_sessions (
  id               INTEGER PRIMARY KEY AUTOINCREMENT,
  plate            TEXT NOT NULL,
  vehicle_type     TEXT,
  entry_time       DATETIME NOT NULL,
  entry_gate       TEXT,
  entry_image      TEXT,
  exit_time        DATETIME,
  exit_gate        TEXT,
  exit_image       TEXT,
  duration_minutes INTEGER,
  charge_amount    REAL DEFAULT 0,
  payment_status   TEXT DEFAULT 'PENDING' CHECK (payment_status IN ('PENDING','PAID')),
  status           TEXT DEFAULT 'ONGOING'  CHECK (status IN ('ONGOING','COMPLETED')),
  created_at       DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY(plate) REFERENCES plates(plate)
);

-- 3. Recognition history (audit / debug)
CREATE TABLE IF NOT EXISTS recognitions (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  timestamp       DATETIME DEFAULT CURRENT_TIMESTAMP,
  gate            TEXT NOT NULL CHECK (gate IN ('ENTRY','EXIT')),
  detected_plate  TEXT,
  confidence      REAL,
  snapshot_path   TEXT,
  action          TEXT CHECK (action IN ('ALLOW','DENY','MANUAL_OVERRIDE','ERROR')),
  reason          TEXT,
  notes           TEXT
);

-- 4. Daily revenue rollup
CREATE TABLE IF NOT EXISTS daily_revenue (
  id                   INTEGER PRIMARY KEY AUTOINCREMENT,
  report_date          DATE UNIQUE,
  total_sessions       INTEGER,
  total_revenue        REAL,
  customer_sessions    INTEGER,
  employee_sessions    INTEGER,
  resident_sessions    INTEGER,
  avg_duration_minutes REAL,
  created_at           DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_plates_plate          ON plates(plate);
CREATE INDEX IF NOT EXISTS idx_sessions_entry_time   ON parking_sessions(entry_time);
CREATE INDEX IF NOT EXISTS idx_sessions_status       ON parking_sessions(status);
CREATE INDEX IF NOT EXISTS idx_recognitions_time     ON recognitions(timestamp);
