-- Plato's Pizza 2015: relational schema (SQLite). Loaded by src/build_db.py.
PRAGMA foreign_keys = ON;

DROP VIEW  IF EXISTS fact_sales;
DROP VIEW  IF EXISTS dim_pizza;
DROP VIEW  IF EXISTS dim_hour;
DROP VIEW  IF EXISTS dim_date;
DROP TABLE IF EXISTS order_details;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS pizzas;
DROP TABLE IF EXISTS pizza_types;
DROP TABLE IF EXISTS holidays;

CREATE TABLE pizza_types (
    pizza_type_id TEXT PRIMARY KEY,
    name          TEXT NOT NULL,
    category      TEXT NOT NULL,
    ingredients   TEXT NOT NULL
);

CREATE TABLE pizzas (
    pizza_id      TEXT PRIMARY KEY,
    pizza_type_id TEXT NOT NULL REFERENCES pizza_types (pizza_type_id),
    size          TEXT NOT NULL CHECK (size IN ('S', 'M', 'L', 'XL', 'XXL')),
    price         REAL NOT NULL CHECK (price > 0)
);

CREATE TABLE orders (
    order_id INTEGER PRIMARY KEY,
    date     TEXT NOT NULL,          -- ISO yyyy-mm-dd
    time     TEXT NOT NULL           -- hh:mm:ss
);

CREATE TABLE order_details (
    order_details_id INTEGER PRIMARY KEY,
    order_id         INTEGER NOT NULL REFERENCES orders (order_id),
    pizza_id         TEXT    NOT NULL REFERENCES pizzas (pizza_id),
    quantity         INTEGER NOT NULL CHECK (quantity > 0)
);

-- Same 14 dates as the Power BI Holidays table
CREATE TABLE holidays (
    date         TEXT PRIMARY KEY,
    holiday_name TEXT NOT NULL,
    holiday_type TEXT NOT NULL
);
INSERT INTO holidays VALUES
    ('2015-01-01', 'New Year''s Day',  'Federal'),
    ('2015-01-19', 'MLK Jr. Day',      'Federal'),
    ('2015-02-14', 'Valentine''s Day', 'Observance'),
    ('2015-02-16', 'Presidents'' Day', 'Federal'),
    ('2015-05-10', 'Mother''s Day',    'Observance'),
    ('2015-05-25', 'Memorial Day',     'Federal'),
    ('2015-06-21', 'Father''s Day',    'Observance'),
    ('2015-07-04', 'Independence Day', 'Federal'),
    ('2015-09-07', 'Labor Day',        'Federal'),
    ('2015-10-12', 'Columbus Day',     'Federal'),
    ('2015-10-31', 'Halloween',        'Observance'),
    ('2015-11-11', 'Veterans Day',     'Federal'),
    ('2015-11-26', 'Thanksgiving',     'Federal'),
    ('2015-12-25', 'Christmas Day',    'Federal');

CREATE INDEX ix_orders_date         ON orders (date);
CREATE INDEX ix_details_order       ON order_details (order_id);
CREATE INDEX ix_details_pizza       ON order_details (pizza_id);
CREATE INDEX ix_pizzas_type         ON pizzas (pizza_type_id);
