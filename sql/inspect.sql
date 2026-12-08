-- Catálogo real, ordenado e sem OIDs, para comparar instalações limpas.
\pset format unaligned
\pset pager off
\echo COLUMNS
SELECT table_name, column_name, data_type, is_nullable,
       numeric_precision, numeric_scale, is_identity, is_generated
FROM information_schema.columns
WHERE table_schema = 'sales_coach'
ORDER BY table_name, ordinal_position;

\echo CONSTRAINTS
SELECT c.relname AS table_name, con.conname, con.contype,
       pg_get_constraintdef(con.oid) AS definition
FROM pg_constraint con
JOIN pg_class c ON c.oid = con.conrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'sales_coach'
ORDER BY c.relname, con.conname;

\echo INDEXES
SELECT tablename, indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'sales_coach'
ORDER BY tablename, indexname;

\echo TRIGGERS
SELECT event_object_table, trigger_name, event_manipulation, action_timing
FROM information_schema.triggers
WHERE trigger_schema = 'sales_coach'
ORDER BY event_object_table, trigger_name;

\echo VIEW
SELECT pg_get_viewdef('sales_coach.revenue_events'::regclass, true);

\echo EXTENSION
SELECT extname, extversion FROM pg_extension WHERE extname = 'btree_gist';

\echo TABLE_COUNT
SELECT count(*) AS base_tables FROM information_schema.tables
WHERE table_schema = 'sales_coach' AND table_type = 'BASE TABLE';
