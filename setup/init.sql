-- ============================================
-- SQL Masterclass: Combined Setup Script
-- Run this to initialize the full database
-- ============================================

-- Load schema
\i /docker-entrypoint-initdb.d/../setup/create_tables.sql

-- Load seed data
\i /docker-entrypoint-initdb.d/../setup/seed_data.sql

-- Verify setup
DO $$
DECLARE
    tbl RECORD;
    cnt BIGINT;
BEGIN
    RAISE NOTICE '========================================';
    RAISE NOTICE 'SQL Masterclass Database Setup Complete';
    RAISE NOTICE '========================================';
    FOR tbl IN
        SELECT tablename FROM pg_tables
        WHERE schemaname = 'public'
        ORDER BY tablename
    LOOP
        EXECUTE format('SELECT count(*) FROM %I', tbl.tablename) INTO cnt;
        RAISE NOTICE '  %-25s %s rows', tbl.tablename, cnt;
    END LOOP;
    RAISE NOTICE '========================================';
END $$;
