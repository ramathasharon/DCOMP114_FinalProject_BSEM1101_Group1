-- 09_supabase_rls.sql : lock the tables down when the database lives on Supabase
-- Run ONCE on Supabase, after 01-08. Not needed on your own PostgreSQL.
--
-- Why: Supabase publishes every table in the "public" schema through a web API
-- that anyone holding the project's public (anon) key can call. Row Level
-- Security (RLS) with NO policies means that API sees zero rows and can change
-- nothing. Our Python app is not affected: it connects as the database owner
-- (postgres), and the owner is not subject to RLS.

DO $$
DECLARE t TEXT;
BEGIN
    FOREACH t IN ARRAY ARRAY['districts','permit_types','offices','office_permit_types',
                             'applicants','permits','permit_history'] LOOP
        EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', t);
    END LOOP;

    -- the API roles exist only on Supabase; skip quietly on a local database
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
        REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM anon, authenticated;
        REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM anon, authenticated;
        REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon, authenticated;
    END IF;
END $$;

-- Check: every table must show rls_enabled = true
-- SELECT relname AS table_name, relrowsecurity AS rls_enabled
--   FROM pg_class WHERE relnamespace = 'public'::regnamespace AND relkind = 'r' ORDER BY 1;
