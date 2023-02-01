-- ============================================
-- SQL Masterclass: Seed Data
-- 1000+ rows of realistic business data
-- ============================================

-- ============================================
-- Departments (8 rows)
-- ============================================
INSERT INTO departments (name, budget) VALUES
('Engineering',     2500000.00),
('Sales',           1800000.00),
('Marketing',       1200000.00),
('Human Resources',  800000.00),
('Finance',          900000.00),
('Operations',      1100000.00),
('Customer Support', 750000.00),
('Product',         1400000.00);

-- ============================================
-- Employees (60 rows)
-- ============================================
INSERT INTO employees (first_name, last_name, email, department_id, manager_id, hire_date, salary, job_title) VALUES
-- Engineering (dept 1)
('Sarah',   'Chen',      'sarah.chen@company.com',       1, NULL,  '2019-03-15', 185000, 'VP Engineering'),
('James',   'Williams',  'james.williams@company.com',   1, 1,     '2019-06-01', 165000, 'Engineering Manager'),
('Maria',   'Garcia',    'maria.garcia@company.com',     1, 2,     '2020-01-10', 145000, 'Senior Engineer'),
('David',   'Kim',       'david.kim@company.com',        1, 2,     '2020-08-20', 140000, 'Senior Engineer'),
('Emily',   'Johnson',   'emily.johnson@company.com',    1, 2,     '2021-02-15', 125000, 'Software Engineer'),
('Alex',    'Rivera',    'alex.rivera@company.com',      1, 2,     '2021-06-01', 120000, 'Software Engineer'),
('Priya',   'Patel',     'priya.patel@company.com',      1, 2,     '2022-01-10', 115000, 'Software Engineer'),
('Ryan',    'O''Brien',  'ryan.obrien@company.com',      1, 2,     '2022-09-01', 105000, 'Junior Engineer'),
-- Sales (dept 2)
('Michael', 'Brown',     'michael.brown@company.com',    2, NULL,  '2018-11-01', 170000, 'VP Sales'),
('Jennifer','Davis',     'jennifer.davis@company.com',   2, 9,     '2019-04-15', 140000, 'Sales Manager'),
('Robert',  'Wilson',    'robert.wilson@company.com',    2, 10,    '2020-03-01', 95000,  'Account Executive'),
('Lisa',    'Anderson',  'lisa.anderson@company.com',    2, 10,    '2020-07-15', 92000,  'Account Executive'),
('Daniel',  'Taylor',    'daniel.taylor@company.com',    2, 10,    '2021-01-20', 88000,  'Account Executive'),
('Amanda',  'Thomas',    'amanda.thomas@company.com',    2, 10,    '2021-08-10', 85000,  'Sales Rep'),
('Kevin',   'Martinez',  'kevin.martinez@company.com',   2, 10,    '2022-03-15', 80000,  'Sales Rep'),
('Rachel',  'Lee',       'rachel.lee@company.com',       2, 10,    '2022-11-01', 78000,  'Sales Rep'),
-- Marketing (dept 3)
('Jessica', 'White',     'jessica.white@company.com',    3, NULL,  '2019-01-15', 160000, 'VP Marketing'),
('Brian',   'Harris',    'brian.harris@company.com',     3, 17,    '2019-09-01', 130000, 'Marketing Manager'),
('Nicole',  'Clark',     'nicole.clark@company.com',     3, 18,    '2020-05-10', 100000, 'Content Strategist'),
('Steven',  'Lewis',     'steven.lewis@company.com',     3, 18,    '2021-03-01', 95000,  'SEO Specialist'),
('Megan',   'Robinson',  'megan.robinson@company.com',   3, 18,    '2021-09-15', 90000,  'Social Media Manager'),
('Tyler',   'Walker',    'tyler.walker@company.com',     3, 18,    '2022-06-01', 82000,  'Marketing Analyst'),
-- HR (dept 4)
('Patricia','Hall',      'patricia.hall@company.com',    4, NULL,  '2018-08-01', 155000, 'VP Human Resources'),
('Andrew',  'Allen',     'andrew.allen@company.com',     4, 23,    '2020-02-15', 110000, 'HR Manager'),
('Diane',   'Young',     'diane.young@company.com',      4, 24,    '2021-04-01', 85000,  'HR Specialist'),
('Chris',   'King',      'chris.king@company.com',       4, 24,    '2022-01-15', 78000,  'Recruiter'),
-- Finance (dept 5)
('Thomas',  'Wright',    'thomas.wright@company.com',    5, NULL,  '2019-02-01', 165000, 'CFO'),
('Sandra',  'Lopez',     'sandra.lopez@company.com',     5, 27,    '2019-10-15', 125000, 'Finance Manager'),
('Mark',    'Hill',      'mark.hill@company.com',        5, 28,    '2020-06-01', 105000, 'Senior Accountant'),
('Karen',   'Scott',     'karen.scott@company.com',      5, 28,    '2021-05-15', 90000,  'Accountant'),
('Jeff',    'Green',     'jeff.green@company.com',       5, 28,    '2022-02-01', 85000,  'Financial Analyst'),
-- Operations (dept 6)
('George',  'Adams',     'george.adams@company.com',     6, NULL,  '2018-06-15', 160000, 'VP Operations'),
('Laura',   'Baker',     'laura.baker@company.com',      6, 32,    '2019-11-01', 120000, 'Operations Manager'),
('Paul',    'Gonzalez',  'paul.gonzalez@company.com',    6, 33,    '2020-04-15', 95000,  'Operations Analyst'),
('Betty',   'Nelson',    'betty.nelson@company.com',     6, 33,    '2021-07-01', 88000,  'Logistics Coordinator'),
('Frank',   'Carter',    'frank.carter@company.com',     6, 33,    '2022-05-15', 82000,  'Supply Chain Analyst'),
-- Customer Support (dept 7)
('Sharon',  'Mitchell',  'sharon.mitchell@company.com',  7, NULL,  '2019-05-01', 140000, 'VP Support'),
('Dennis',  'Perez',     'dennis.perez@company.com',     7, 37,    '2020-01-15', 105000, 'Support Manager'),
('Janet',   'Roberts',   'janet.roberts@company.com',    7, 38,    '2020-09-01', 72000,  'Support Specialist'),
('Roy',     'Turner',    'roy.turner@company.com',       7, 38,    '2021-03-15', 70000,  'Support Specialist'),
('Debra',   'Phillips',  'debra.phillips@company.com',   7, 38,    '2021-10-01', 68000,  'Support Specialist'),
('Wayne',   'Campbell',  'wayne.campbell@company.com',   7, 38,    '2022-04-15', 65000,  'Support Associate'),
('Tina',    'Parker',    'tina.parker@company.com',      7, 38,    '2022-10-01', 62000,  'Support Associate'),
-- Product (dept 8)
('Martha',  'Evans',     'martha.evans@company.com',     8, NULL,  '2019-04-01', 170000, 'VP Product'),
('Larry',   'Edwards',   'larry.edwards@company.com',    8, 44,    '2019-09-15', 145000, 'Product Manager'),
('Carolyn', 'Collins',   'carolyn.collins@company.com',  8, 44,    '2020-06-10', 135000, 'Senior Product Manager'),
('Douglas', 'Stewart',   'douglas.stewart@company.com',  8, 45,    '2021-01-15', 115000, 'Product Analyst'),
('Ruth',    'Sanchez',   'ruth.sanchez@company.com',     8, 45,    '2021-08-01', 110000, 'UX Designer'),
('Albert',  'Morris',    'albert.morris@company.com',    8, 45,    '2022-03-01', 100000, 'UX Researcher'),
-- Additional engineering hires
('Hannah',  'Rogers',    'hannah.rogers@company.com',    1, 3,     '2022-11-15', 110000, 'Software Engineer'),
('Oscar',   'Reed',      'oscar.reed@company.com',       1, 3,     '2023-01-10', 108000, 'Software Engineer'),
('Sophia',  'Cook',      'sophia.cook@company.com',      1, 4,     '2023-03-01', 100000, 'Junior Engineer'),
('Ethan',   'Morgan',    'ethan.morgan@company.com',     1, 4,     '2023-06-15', 98000,  'Junior Engineer'),
('Olivia',  'Bell',      'olivia.bell@company.com',      2, 10,    '2023-02-01', 82000,  'Sales Rep'),
('Lucas',   'Murphy',    'lucas.murphy@company.com',     3, 18,    '2023-04-15', 80000,  'Marketing Coordinator'),
('Ava',     'Bailey',    'ava.bailey@company.com',       6, 33,    '2023-05-01', 78000,  'Operations Associate'),
('Noah',    'Rivera',    'noah.rivera@company.com',      7, 38,    '2023-07-01', 60000,  'Support Associate'),
('Isabella','Cooper',    'isabella.cooper@company.com',  8, 46,    '2023-08-15', 95000,  'Product Analyst'),
('Liam',    'Howard',    'liam.howard@company.com',      5, 28,    '2023-09-01', 82000,  'Junior Accountant');

-- ============================================
-- Categories (15 rows, hierarchical)
-- ============================================
INSERT INTO categories (name, parent_id, description) VALUES
('Electronics',     NULL,  'Electronic devices and accessories'),
('Computers',       1,     'Desktop and laptop computers'),
('Smartphones',     1,     'Mobile phones and accessories'),
('Audio',           1,     'Headphones, speakers, and audio equipment'),
('Clothing',        NULL,  'Apparel and fashion'),
('Men''s Clothing', 5,     'Men''s apparel'),
('Women''s Clothing',5,    'Women''s apparel'),
('Home & Garden',   NULL,  'Home furnishings and garden supplies'),
('Furniture',       8,     'Home and office furniture'),
('Kitchen',         8,     'Kitchen appliances and utensils'),
('Books',           NULL,  'Physical and digital books'),
('Technical',       11,    'Programming and technical books'),
('Fiction',         11,    'Novels and fiction'),
('Sports',          NULL,  'Sports equipment and apparel'),
('Fitness',         14,    'Gym and fitness equipment');

-- ============================================
-- Products (80 rows)
-- ============================================
INSERT INTO products (name, category_id, price, cost, stock_quantity, weight_kg) VALUES
('Laptop Pro 15',           2,  1299.99,  850.00,  150, 1.80),
('Laptop Air 13',           2,   999.99,  650.00,  200, 1.20),
('Desktop Workstation',     2,  1899.99, 1200.00,   75, 8.50),
('Budget Laptop',           2,   499.99,  320.00,  300, 2.00),
('Gaming Laptop',           2,  1799.99, 1150.00,  100, 2.50),
('Smartphone X',            3,   899.99,  550.00,  400, 0.18),
('Smartphone Lite',         3,   449.99,  270.00,  500, 0.16),
('Smartphone Pro Max',      3,  1199.99,  720.00,  250, 0.22),
('Phone Case Premium',      3,    39.99,   12.00, 1000, 0.05),
('Screen Protector',        3,    14.99,    3.00, 2000, 0.01),
('Wireless Earbuds',        4,   149.99,   75.00,  600, 0.05),
('Over-Ear Headphones',     4,   249.99,  130.00,  300, 0.30),
('Bluetooth Speaker',       4,    79.99,   40.00,  450, 0.50),
('Soundbar',                4,   299.99,  170.00,  200, 3.00),
('Portable Speaker Mini',   4,    49.99,   22.00,  700, 0.25),
('Men''s T-Shirt Basic',    6,    24.99,    8.00, 1500, 0.20),
('Men''s Jeans Slim',       6,    59.99,   22.00,  800, 0.60),
('Men''s Jacket Winter',    6,   129.99,   55.00,  300, 1.20),
('Men''s Sneakers',         6,    89.99,   35.00,  600, 0.80),
('Men''s Dress Shirt',      6,    49.99,   18.00,  500, 0.25),
('Women''s Blouse',         7,    44.99,   16.00,  700, 0.20),
('Women''s Jeans Bootcut',  7,    64.99,   24.00,  600, 0.65),
('Women''s Dress Summer',   7,    79.99,   30.00,  400, 0.30),
('Women''s Sneakers',       7,    94.99,   38.00,  500, 0.75),
('Women''s Jacket Leather', 7,   199.99,   85.00,  200, 1.50),
('Sofa 3-Seater',           9,   799.99,  400.00,   50, 45.00),
('Office Chair Ergo',       9,   349.99,  180.00,  150, 12.00),
('Bookshelf Oak',           9,   199.99,   90.00,  100, 20.00),
('Dining Table Set',        9,   599.99,  300.00,   40, 35.00),
('Standing Desk',           9,   449.99,  220.00,  120, 25.00),
('Coffee Maker Pro',       10,    89.99,   40.00,  350, 3.50),
('Blender High-Speed',     10,   129.99,   60.00,  250, 2.80),
('Toaster Oven',           10,    69.99,   30.00,  400, 4.00),
('Knife Set Chef',         10,   149.99,   65.00,  200, 2.00),
('Instant Pot',            10,    99.99,   48.00,  300, 5.50),
('Python Crash Course',    12,    39.99,   12.00,  500, 0.80),
('SQL in 10 Minutes',      12,    29.99,    9.00,  400, 0.50),
('Clean Code',             12,    44.99,   14.00,  350, 0.70),
('System Design Interview',12,   49.99,   16.00,  300, 0.90),
('Data Structures & Algo', 12,    54.99,   18.00,  250, 1.00),
('The Great Gatsby',       13,    12.99,    4.00,  600, 0.30),
('To Kill a Mockingbird',  13,    14.99,    5.00,  550, 0.35),
('1984',                   13,    11.99,    3.50,  700, 0.28),
('Dune',                   13,    16.99,    6.00,  450, 0.45),
('Project Hail Mary',      13,    15.99,    5.50,  500, 0.40),
('Yoga Mat Premium',       15,    49.99,   18.00,  800, 1.50),
('Dumbbell Set 20kg',      15,    79.99,   35.00,  300, 20.00),
('Resistance Bands Set',   15,    29.99,   10.00, 1000, 0.30),
('Treadmill Home',         15,   699.99,  380.00,   60, 50.00),
('Exercise Bike',          15,   499.99,  260.00,   80, 35.00),
('Wireless Mouse',          2,    29.99,   10.00,  900, 0.08),
('Mechanical Keyboard',     2,    99.99,   45.00,  400, 0.80),
('Monitor 27" 4K',          2,   449.99,  250.00,  200, 5.00),
('USB-C Hub',               2,    49.99,   18.00,  600, 0.10),
('External SSD 1TB',        2,    89.99,   45.00,  350, 0.05),
('Webcam HD',               2,    79.99,   35.00,  500, 0.15),
('Men''s Watch Classic',    6,   149.99,   60.00,  250, 0.10),
('Men''s Sunglasses',       6,    89.99,   30.00,  400, 0.04),
('Women''s Watch Gold',     7,   179.99,   72.00,  200, 0.08),
('Women''s Handbag',        7,   129.99,   50.00,  300, 0.60),
('Throw Pillow Set',        9,    39.99,   14.00,  500, 0.80),
('Area Rug 5x7',            9,   149.99,   65.00,  150, 4.00),
('Table Lamp Modern',       9,    59.99,   25.00,  350, 1.50),
('Wall Clock',              9,    34.99,   12.00,  400, 0.50),
('Air Fryer XL',           10,   119.99,   55.00,  280, 5.00),
('Electric Kettle',        10,    39.99,   15.00,  500, 0.90),
('Mixing Bowl Set',        10,    34.99,   12.00,  450, 1.50),
('Cutting Board Bamboo',   10,    24.99,    8.00,  600, 0.80),
('The Lean Startup',       12,    29.99,    9.00,  350, 0.40),
('Atomic Habits',          12,    27.99,    8.50,  400, 0.35),
('Jump Rope Speed',        15,    19.99,    6.00, 1200, 0.20),
('Foam Roller',            15,    24.99,    8.00,  700, 0.50),
('Pull-Up Bar',            15,    34.99,   14.00,  400, 2.00),
('Kettlebell 16kg',        15,    44.99,   20.00,  350, 16.00),
('Water Bottle Insulated', 15,    24.99,    7.00,  900, 0.30),
('Running Shoes Men',      14,   119.99,   50.00,  300, 0.70),
('Running Shoes Women',    14,   119.99,   50.00,  300, 0.60),
('Tennis Racket Pro',       14,   199.99,   90.00,  150, 0.30),
('Basketball Official',    14,    29.99,   12.00,  500, 0.60),
('Soccer Ball',            14,    24.99,   10.00,  600, 0.43);

-- ============================================
-- Customers (200 rows)
-- ============================================
INSERT INTO customers (first_name, last_name, email, phone, city, state, country, signup_date, tier, lifetime_value)
SELECT
    first_names.name,
    last_names.name,
    LOWER(first_names.name || '.' || last_names.name || row_number() OVER () || '@email.com'),
    '555-' || LPAD((random()*9999)::int::text, 4, '0'),
    cities.name,
    states.name,
    'US',
    '2020-01-01'::date + (random() * 1200)::int * INTERVAL '1 day',
    (ARRAY['standard','silver','gold','platinum'])[1 + (random()*3)::int],
    (random() * 5000)::numeric(12,2)
FROM
    (VALUES ('Emma'),('Liam'),('Olivia'),('Noah'),('Ava'),('Ethan'),('Sophia'),('Mason'),
            ('Isabella'),('Logan'),('Mia'),('Lucas'),('Charlotte'),('Jack'),('Amelia'),
            ('Aiden'),('Harper'),('Caden'),('Evelyn'),('Grayson')) AS first_names(name),
    (VALUES ('Smith'),('Johnson'),('Brown'),('Jones'),('Garcia'),('Miller'),('Davis'),('Wilson'),
            ('Anderson'),('Thomas')) AS last_names(name),
    (VALUES ('New York'),('Los Angeles'),('Chicago'),('Houston'),('Phoenix'),
            ('Philadelphia'),('San Antonio'),('San Diego'),('Dallas'),('Austin')) AS cities(name),
    (VALUES ('NY'),('CA'),('IL'),('TX'),('AZ'),('PA'),('TX'),('CA'),('TX'),('TX')) AS states(name)
WHERE random() < 0.1   -- ~200 rows from 2000 combinations
LIMIT 200;

-- Fill in more customers to ensure we have 200
INSERT INTO customers (first_name, last_name, email, phone, city, state, country, signup_date, tier, lifetime_value)
SELECT
    (ARRAY['James','Mary','John','Patricia','Robert','Jennifer','Michael','Linda','William','Elizabeth',
           'David','Barbara','Richard','Susan','Joseph','Jessica','Thomas','Sarah','Charles','Karen'])[1 + (i % 20)],
    (ARRAY['Martinez','Robinson','Clark','Rodriguez','Lewis','Lee','Walker','Hall','Allen','Young',
           'King','Wright','Scott','Torres','Nguyen','Hill','Flores','Green','Adams','Nelson'])[1 + (i % 20)],
    'customer' || i || '@email.com',
    '555-' || LPAD(i::text, 4, '0'),
    (ARRAY['Seattle','Boston','Denver','Atlanta','Miami','Portland','Nashville','Raleigh','Minneapolis','Detroit'])[1 + (i % 10)],
    (ARRAY['WA','MA','CO','GA','FL','OR','TN','NC','MN','MI'])[1 + (i % 10)],
    'US',
    '2020-01-01'::date + (i * 3) * INTERVAL '1 day',
    (ARRAY['standard','silver','gold','platinum'])[1 + (i % 4)],
    (100 + i * 23.50)::numeric(12,2)
FROM generate_series(1, 200) AS s(i)
ON CONFLICT (email) DO NOTHING;

-- ============================================
-- Orders (500 rows)
-- ============================================
INSERT INTO orders (customer_id, order_date, status, total_amount, discount_pct, shipping_cost, payment_method, channel)
SELECT
    1 + (random() * 199)::int AS customer_id,
    '2021-01-01'::timestamp + (random() * 1500)::int * INTERVAL '1 day' + (random() * 86400)::int * INTERVAL '1 second',
    (ARRAY['pending','processing','shipped','delivered','delivered','delivered','delivered','cancelled','returned'])[1 + (random()*8)::int],
    (50 + random() * 950)::numeric(12,2),
    CASE WHEN random() < 0.3 THEN (random()*20)::numeric(5,2) ELSE 0 END,
    CASE WHEN random() < 0.2 THEN 0 ELSE (5 + random()*15)::numeric(8,2) END,
    (ARRAY['credit_card','debit_card','paypal','bank_transfer','apple_pay'])[1 + (random()*4)::int],
    (ARRAY['web','web','mobile','mobile','in_store','phone'])[1 + (random()*5)::int]
FROM generate_series(1, 500);

-- ============================================
-- Order Items (1200 rows)
-- ============================================
INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount)
SELECT
    1 + (random() * 499)::int AS order_id,
    1 + (random() * 79)::int  AS product_id,
    1 + (random() * 4)::int   AS quantity,
    p.price,
    CASE WHEN random() < 0.2 THEN (p.price * random() * 0.15)::numeric(10,2) ELSE 0 END
FROM generate_series(1, 1200) AS s(i)
CROSS JOIN LATERAL (
    SELECT price FROM products WHERE product_id = 1 + (random() * 79)::int LIMIT 1
) p;

-- ============================================
-- Sessions (400 rows)
-- ============================================
INSERT INTO sessions (customer_id, session_start, session_end, device_type, browser, landing_page, utm_source, utm_medium, utm_campaign)
SELECT
    1 + (random() * 199)::int,
    ts,
    ts + (random() * 3600)::int * INTERVAL '1 second',
    (ARRAY['desktop','mobile','tablet'])[1 + (random()*2)::int],
    (ARRAY['Chrome','Firefox','Safari','Edge'])[1 + (random()*3)::int],
    (ARRAY['/','/products','/pricing','/blog','/about'])[1 + (random()*4)::int],
    CASE WHEN random() < 0.6 THEN (ARRAY['google','facebook','twitter','email','direct'])[1 + (random()*4)::int] ELSE NULL END,
    CASE WHEN random() < 0.5 THEN (ARRAY['cpc','organic','social','referral'])[1 + (random()*3)::int] ELSE NULL END,
    CASE WHEN random() < 0.3 THEN (ARRAY['spring_sale','summer_promo','holiday_deals','welcome_10'])[1 + (random()*3)::int] ELSE NULL END
FROM (
    SELECT '2022-01-01'::timestamp + (random() * 1200)::int * INTERVAL '1 day' + (random() * 86400)::int * INTERVAL '1 second' AS ts
    FROM generate_series(1, 400)
) sub;

-- ============================================
-- Page Events (2000 rows)
-- ============================================
INSERT INTO page_events (session_id, event_type, page_url, event_timestamp, event_data)
SELECT
    1 + (random() * 399)::int AS session_id,
    evt_type,
    (ARRAY['/','/products','/product/123','/cart','/checkout','/order-confirmation','/blog/sql-tips','/pricing'])[1 + (random()*7)::int],
    '2022-01-01'::timestamp + (random() * 1200)::int * INTERVAL '1 day' + (random() * 86400)::int * INTERVAL '1 second',
    CASE
        WHEN evt_type = 'page_view'   THEN jsonb_build_object('referrer', 'https://google.com', 'load_time_ms', (200 + random()*800)::int)
        WHEN evt_type = 'add_to_cart' THEN jsonb_build_object('product_id', 1 + (random()*79)::int, 'quantity', 1 + (random()*3)::int)
        WHEN evt_type = 'purchase'    THEN jsonb_build_object('order_total', (50 + random()*500)::numeric(10,2))
        WHEN evt_type = 'click'       THEN jsonb_build_object('element', (ARRAY['button','link','image','nav'])[1 + (random()*3)::int])
        ELSE '{}'::jsonb
    END
FROM generate_series(1, 2000) AS s(i),
     LATERAL (SELECT (ARRAY['page_view','page_view','page_view','click','click','add_to_cart','purchase','search'])[1 + (random()*7)::int] AS evt_type) e;

-- ============================================
-- A/B Tests (5 rows)
-- ============================================
INSERT INTO ab_tests (test_name, start_date, end_date, status, description) VALUES
('Checkout Button Color',    '2023-01-15', '2023-02-15', 'completed', 'Test green vs blue checkout button'),
('Homepage Hero Image',      '2023-03-01', '2023-04-01', 'completed', 'Test lifestyle vs product hero image'),
('Pricing Page Layout',      '2023-06-01', '2023-07-15', 'completed', 'Test horizontal vs vertical pricing cards'),
('Mobile Nav Redesign',      '2023-09-01', '2023-10-15', 'completed', 'Test hamburger vs bottom nav on mobile'),
('Free Shipping Threshold',  '2024-01-01', NULL,         'running',   'Test $50 vs $75 free shipping minimum');

-- ============================================
-- A/B Test Assignments (300 rows)
-- ============================================
INSERT INTO ab_test_assignments (test_id, customer_id, variant, assigned_at, converted, conversion_at, revenue)
SELECT
    test_id,
    1 + (random() * 199)::int,
    (ARRAY['control','treatment_a','treatment_b'])[1 + (random()*2)::int],
    start_date::timestamp + (random() * 30)::int * INTERVAL '1 day',
    random() < conversion_rate,
    CASE WHEN random() < conversion_rate
         THEN start_date::timestamp + (random() * 30)::int * INTERVAL '1 day' + (random() * 48)::int * INTERVAL '1 hour'
         ELSE NULL END,
    CASE WHEN random() < conversion_rate THEN (30 + random() * 200)::numeric(10,2) ELSE 0 END
FROM ab_tests
CROSS JOIN generate_series(1, 60),
LATERAL (SELECT CASE WHEN test_id <= 3 THEN 0.15 ELSE 0.10 END AS conversion_rate) cr;

-- ============================================
-- Suppliers (10 rows)
-- ============================================
INSERT INTO suppliers (name, contact_email, country, lead_time_days, reliability_score, is_active) VALUES
('TechSource Global',       'orders@techsource.com',     'China',        21, 0.92, TRUE),
('Pacific Components',      'supply@pacificcomp.com',    'Taiwan',       18, 0.95, TRUE),
('EuroTextile GmbH',        'orders@eurotextile.de',     'Germany',      14, 0.88, TRUE),
('Furniture Craft Co',      'sales@furniturecraft.com',  'Vietnam',      25, 0.85, TRUE),
('BookPrint USA',            'orders@bookprint.com',     'US',            7, 0.97, TRUE),
('SportGear Manufacturing', 'supply@sportgear.com',      'Thailand',    20, 0.90, TRUE),
('KitchenWare Solutions',   'orders@kitchenware.com',    'Japan',        16, 0.93, TRUE),
('QuickShip Logistics',     'fulfillment@quickship.com', 'US',            3, 0.96, TRUE),
('Global Audio Corp',       'supply@globalaudio.com',    'South Korea',  15, 0.91, TRUE),
('ValueParts Inc',          'orders@valueparts.com',     'Mexico',       10, 0.87, FALSE);

-- ============================================
-- Inventory Logs (400 rows)
-- ============================================
INSERT INTO inventory_logs (product_id, change_type, quantity_change, logged_at, notes)
SELECT
    1 + (random() * 79)::int,
    (ARRAY['restock','sale','sale','sale','adjustment','return'])[1 + (random()*5)::int],
    CASE
        WHEN ct = 'restock'    THEN (50 + random()*200)::int
        WHEN ct = 'sale'       THEN -(1 + (random()*5)::int)
        WHEN ct = 'return'     THEN (1 + (random()*2)::int)
        ELSE (random()*20 - 10)::int
    END,
    '2022-01-01'::timestamp + (random() * 1200)::int * INTERVAL '1 day',
    CASE ct
        WHEN 'restock'    THEN 'Regular restock from supplier'
        WHEN 'sale'       THEN 'Customer order fulfilled'
        WHEN 'return'     THEN 'Customer return processed'
        ELSE 'Inventory count adjustment'
    END
FROM generate_series(1, 400) AS s(i),
     LATERAL (SELECT (ARRAY['restock','sale','sale','sale','adjustment','return'])[1 + (random()*5)::int] AS ct) t;

-- ============================================
-- Shipments (350 rows)
-- ============================================
INSERT INTO shipments (order_id, supplier_id, shipped_date, delivered_date, carrier, tracking_number, status)
SELECT
    oid,
    1 + (random() * 9)::int,
    order_date + (random() * 3)::int * INTERVAL '1 day',
    CASE WHEN random() < 0.85
         THEN order_date + (3 + random() * 7)::int * INTERVAL '1 day'
         ELSE NULL END,
    (ARRAY['FedEx','UPS','USPS','DHL'])[1 + (random()*3)::int],
    'TRK' || LPAD(oid::text, 6, '0') || LPAD((random()*9999)::int::text, 4, '0'),
    CASE
        WHEN random() < 0.70 THEN 'delivered'
        WHEN random() < 0.85 THEN 'in_transit'
        WHEN random() < 0.98 THEN 'pending'
        ELSE 'lost'
    END
FROM (SELECT order_id AS oid, order_date FROM orders WHERE status IN ('shipped','delivered') LIMIT 350) sub;
