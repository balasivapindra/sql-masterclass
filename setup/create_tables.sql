-- ============================================
-- SQL Masterclass: Database Schema
-- PostgreSQL 14+
-- ============================================

-- Drop existing tables (in dependency order)
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS categories CASCADE;
DROP TABLE IF EXISTS customers CASCADE;
DROP TABLE IF EXISTS employees CASCADE;
DROP TABLE IF EXISTS departments CASCADE;
DROP TABLE IF EXISTS page_events CASCADE;
DROP TABLE IF EXISTS sessions CASCADE;
DROP TABLE IF EXISTS ab_test_assignments CASCADE;
DROP TABLE IF EXISTS ab_tests CASCADE;
DROP TABLE IF EXISTS inventory_logs CASCADE;
DROP TABLE IF EXISTS suppliers CASCADE;
DROP TABLE IF EXISTS shipments CASCADE;

-- ============================================
-- Core Business Tables
-- ============================================

CREATE TABLE departments (
    department_id   SERIAL PRIMARY KEY,
    name            VARCHAR(100) NOT NULL,
    budget          NUMERIC(12,2),
    created_at      TIMESTAMP DEFAULT NOW()
);

CREATE TABLE employees (
    employee_id     SERIAL PRIMARY KEY,
    first_name      VARCHAR(50) NOT NULL,
    last_name       VARCHAR(50) NOT NULL,
    email           VARCHAR(150) UNIQUE NOT NULL,
    department_id   INT REFERENCES departments(department_id),
    manager_id      INT REFERENCES employees(employee_id),
    hire_date       DATE NOT NULL,
    salary          NUMERIC(10,2) NOT NULL,
    job_title       VARCHAR(100),
    is_active       BOOLEAN DEFAULT TRUE,
    created_at      TIMESTAMP DEFAULT NOW()
);

CREATE TABLE categories (
    category_id     SERIAL PRIMARY KEY,
    name            VARCHAR(100) NOT NULL,
    parent_id       INT REFERENCES categories(category_id),
    description     TEXT
);

CREATE TABLE products (
    product_id      SERIAL PRIMARY KEY,
    name            VARCHAR(200) NOT NULL,
    category_id     INT REFERENCES categories(category_id),
    price           NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    cost            NUMERIC(10,2) NOT NULL CHECK (cost >= 0),
    stock_quantity  INT DEFAULT 0,
    weight_kg       NUMERIC(6,2),
    is_active       BOOLEAN DEFAULT TRUE,
    created_at      TIMESTAMP DEFAULT NOW(),
    updated_at      TIMESTAMP DEFAULT NOW()
);

CREATE TABLE customers (
    customer_id     SERIAL PRIMARY KEY,
    first_name      VARCHAR(50) NOT NULL,
    last_name       VARCHAR(50) NOT NULL,
    email           VARCHAR(150) UNIQUE NOT NULL,
    phone           VARCHAR(20),
    city            VARCHAR(100),
    state           VARCHAR(50),
    country         VARCHAR(50) DEFAULT 'US',
    signup_date     DATE NOT NULL,
    tier            VARCHAR(20) DEFAULT 'standard' CHECK (tier IN ('standard','silver','gold','platinum')),
    lifetime_value  NUMERIC(12,2) DEFAULT 0,
    created_at      TIMESTAMP DEFAULT NOW()
);

CREATE TABLE orders (
    order_id        SERIAL PRIMARY KEY,
    customer_id     INT NOT NULL REFERENCES customers(customer_id),
    order_date      TIMESTAMP NOT NULL,
    status          VARCHAR(20) NOT NULL CHECK (status IN ('pending','processing','shipped','delivered','cancelled','returned')),
    total_amount    NUMERIC(12,2) NOT NULL,
    discount_pct    NUMERIC(5,2) DEFAULT 0,
    shipping_cost   NUMERIC(8,2) DEFAULT 0,
    payment_method  VARCHAR(30),
    channel         VARCHAR(20) DEFAULT 'web' CHECK (channel IN ('web','mobile','in_store','phone')),
    created_at      TIMESTAMP DEFAULT NOW()
);

CREATE TABLE order_items (
    item_id         SERIAL PRIMARY KEY,
    order_id        INT NOT NULL REFERENCES orders(order_id),
    product_id      INT NOT NULL REFERENCES products(product_id),
    quantity        INT NOT NULL CHECK (quantity > 0),
    unit_price      NUMERIC(10,2) NOT NULL,
    discount        NUMERIC(10,2) DEFAULT 0,
    created_at      TIMESTAMP DEFAULT NOW()
);

-- ============================================
-- Analytics / Event Tables
-- ============================================

CREATE TABLE sessions (
    session_id      SERIAL PRIMARY KEY,
    customer_id     INT REFERENCES customers(customer_id),
    session_start   TIMESTAMP NOT NULL,
    session_end     TIMESTAMP,
    device_type     VARCHAR(20) CHECK (device_type IN ('desktop','mobile','tablet')),
    browser         VARCHAR(50),
    landing_page    VARCHAR(200),
    utm_source      VARCHAR(100),
    utm_medium      VARCHAR(100),
    utm_campaign    VARCHAR(100)
);

CREATE TABLE page_events (
    event_id        SERIAL PRIMARY KEY,
    session_id      INT NOT NULL REFERENCES sessions(session_id),
    event_type      VARCHAR(50) NOT NULL,
    page_url        VARCHAR(300),
    event_timestamp TIMESTAMP NOT NULL,
    event_data      JSONB
);

-- ============================================
-- A/B Testing Tables
-- ============================================

CREATE TABLE ab_tests (
    test_id         SERIAL PRIMARY KEY,
    test_name       VARCHAR(150) NOT NULL,
    start_date      DATE NOT NULL,
    end_date        DATE,
    status          VARCHAR(20) DEFAULT 'running',
    description     TEXT
);

CREATE TABLE ab_test_assignments (
    assignment_id   SERIAL PRIMARY KEY,
    test_id         INT NOT NULL REFERENCES ab_tests(test_id),
    customer_id     INT NOT NULL REFERENCES customers(customer_id),
    variant         VARCHAR(10) NOT NULL CHECK (variant IN ('control','treatment_a','treatment_b')),
    assigned_at     TIMESTAMP DEFAULT NOW(),
    converted       BOOLEAN DEFAULT FALSE,
    conversion_at   TIMESTAMP,
    revenue         NUMERIC(10,2) DEFAULT 0
);

-- ============================================
-- Supply Chain Tables
-- ============================================

CREATE TABLE suppliers (
    supplier_id     SERIAL PRIMARY KEY,
    name            VARCHAR(200) NOT NULL,
    contact_email   VARCHAR(150),
    country         VARCHAR(50),
    lead_time_days  INT,
    reliability_score NUMERIC(3,2) CHECK (reliability_score BETWEEN 0 AND 1),
    is_active       BOOLEAN DEFAULT TRUE
);

CREATE TABLE inventory_logs (
    log_id          SERIAL PRIMARY KEY,
    product_id      INT NOT NULL REFERENCES products(product_id),
    change_type     VARCHAR(20) NOT NULL CHECK (change_type IN ('restock','sale','adjustment','return')),
    quantity_change INT NOT NULL,
    logged_at       TIMESTAMP DEFAULT NOW(),
    notes           TEXT
);

CREATE TABLE shipments (
    shipment_id     SERIAL PRIMARY KEY,
    order_id        INT NOT NULL REFERENCES orders(order_id),
    supplier_id     INT REFERENCES suppliers(supplier_id),
    shipped_date    TIMESTAMP,
    delivered_date  TIMESTAMP,
    carrier         VARCHAR(50),
    tracking_number VARCHAR(100),
    status          VARCHAR(20) DEFAULT 'pending' CHECK (status IN ('pending','in_transit','delivered','lost'))
);

-- ============================================
-- Indexes for Performance
-- ============================================

CREATE INDEX idx_orders_customer      ON orders(customer_id);
CREATE INDEX idx_orders_date          ON orders(order_date);
CREATE INDEX idx_orders_status        ON orders(status);
CREATE INDEX idx_order_items_order    ON order_items(order_id);
CREATE INDEX idx_order_items_product  ON order_items(product_id);
CREATE INDEX idx_products_category    ON products(category_id);
CREATE INDEX idx_employees_dept       ON employees(department_id);
CREATE INDEX idx_employees_manager    ON employees(manager_id);
CREATE INDEX idx_sessions_customer    ON sessions(customer_id);
CREATE INDEX idx_sessions_start       ON sessions(session_start);
CREATE INDEX idx_page_events_session  ON page_events(session_id);
CREATE INDEX idx_page_events_time     ON page_events(event_timestamp);
CREATE INDEX idx_inventory_product    ON inventory_logs(product_id);
CREATE INDEX idx_shipments_order      ON shipments(order_id);
