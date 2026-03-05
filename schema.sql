PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS medicines (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    name        TEXT    NOT NULL,
    category    TEXT,
    unit        TEXT,
    expiry_days INTEGER DEFAULT 365
);

CREATE TABLE IF NOT EXISTS suppliers (
    id                INTEGER PRIMARY KEY AUTOINCREMENT,
    name              TEXT    NOT NULL,
    country           TEXT,
    lead_time_days    INTEGER,
    reliability_score REAL
);

CREATE TABLE IF NOT EXISTS hospitals (
    id      INTEGER PRIMARY KEY AUTOINCREMENT,
    name    TEXT NOT NULL,
    city    TEXT,
    country TEXT,
    type    TEXT
);

CREATE TABLE IF NOT EXISTS inventory (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    hospital_id   INTEGER REFERENCES hospitals(id),
    medicine_id   INTEGER REFERENCES medicines(id),
    current_stock INTEGER,
    safety_stock  INTEGER
);

CREATE TABLE IF NOT EXISTS orders (
    id                INTEGER PRIMARY KEY AUTOINCREMENT,
    hospital_id       INTEGER REFERENCES hospitals(id),
    supplier_id       INTEGER REFERENCES suppliers(id),
    order_date        DATE,
    expected_delivery DATE,
    actual_delivery   DATE,
    status            TEXT
);

CREATE TABLE IF NOT EXISTS order_items (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    order_id    INTEGER REFERENCES orders(id),
    medicine_id INTEGER REFERENCES medicines(id),
    quantity    INTEGER
);

CREATE TABLE IF NOT EXISTS dispensing_history (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    hospital_id     INTEGER REFERENCES hospitals(id),
    medicine_id     INTEGER REFERENCES medicines(id),
    date            DATE,
    units_dispensed INTEGER
);

CREATE INDEX IF NOT EXISTS idx_inventory_hospital   ON inventory(hospital_id);
CREATE INDEX IF NOT EXISTS idx_inventory_medicine   ON inventory(medicine_id);
CREATE INDEX IF NOT EXISTS idx_orders_hospital      ON orders(hospital_id);
CREATE INDEX IF NOT EXISTS idx_orders_supplier      ON orders(supplier_id);
CREATE INDEX IF NOT EXISTS idx_order_items_order    ON order_items(order_id);
CREATE INDEX IF NOT EXISTS idx_order_items_medicine ON order_items(medicine_id);
CREATE INDEX IF NOT EXISTS idx_disp_hospital        ON dispensing_history(hospital_id);
CREATE INDEX IF NOT EXISTS idx_disp_medicine        ON dispensing_history(medicine_id);
CREATE INDEX IF NOT EXISTS idx_disp_date            ON dispensing_history(date);