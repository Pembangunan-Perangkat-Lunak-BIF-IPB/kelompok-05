-- VarEscape / PostgreSQL 16. Run only with backend stopped, after backup.
-- No data deletion or status updates. All DDL in one transaction.
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '120s';
SET LOCAL search_path = public, pg_catalog;
DO $$
BEGIN
    IF current_database() <> 'varescape_db' THEN
        RAISE EXCEPTION 'Wrong database: %', current_database();
    END IF;
END $$;
LOCK TABLE public.analysis_runs, public.uploaded_files, public.variant_filter_results IN ACCESS EXCLUSIVE MODE;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM public.analysis_runs WHERE min_base_quality NOT BETWEEN 0 AND 60 OR max_depth NOT BETWEEN 100 AND 100000) THEN
        RAISE EXCEPTION 'Existing parameters violate target limits. No data changed.';
    END IF;
    IF EXISTS (SELECT 1 FROM public.uploaded_files WHERE file_type::text NOT IN ('FASTQ_R1','FASTQ_R2','FASTA')) THEN
        RAISE EXCEPTION 'Legacy file types still have rows. No data changed.';
    END IF;
    IF EXISTS (SELECT 1 FROM public.variant_filter_results WHERE filter_status NOT IN ('PASS','FILTERED')) THEN
        RAISE EXCEPTION 'Invalid audit status found. No data changed.';
    END IF;
    IF (SELECT data_type FROM information_schema.columns WHERE table_schema='public' AND table_name='variant_filter_results' AND column_name='id') IS DISTINCT FROM 'bigint' THEN
        RAISE EXCEPTION 'Audit id does not match expected BIGINT. Inspect schema before migration.';
    END IF;
END $$;

-- Refuse to discard or relabel historical statuses.
DO $$
DECLARE labels text[];
BEGIN
    IF EXISTS (SELECT 1 FROM public.analysis_runs WHERE status::text NOT IN ('PENDING','RUNNING','COMPLETED','FAILED')) THEN
        RAISE EXCEPTION 'Non-final status rows exist; review them before removing enum values.';
    END IF;
    SELECT array_agg(e.enumlabel::text ORDER BY e.enumsortorder) INTO labels
    FROM pg_enum e WHERE e.enumtypid = 'public.runstatus'::regtype;
    IF labels = ARRAY['PENDING','RUNNING','COMPLETED','FAILED','CANCELLED']::text[] THEN
        ALTER TYPE public.runstatus RENAME TO runstatus_legacy_20261205;
        CREATE TYPE public.runstatus AS ENUM ('PENDING','RUNNING','COMPLETED','FAILED');
        ALTER TABLE public.analysis_runs ALTER COLUMN status TYPE public.runstatus
            USING (status::text::public.runstatus);
        DROP TYPE public.runstatus_legacy_20261205 RESTRICT;
    ELSIF labels IS DISTINCT FROM ARRAY['PENDING','RUNNING','COMPLETED','FAILED']::text[] THEN
        RAISE EXCEPTION 'Unexpected runstatus enum labels: %', labels;
    END IF;
END $$;

-- PostgreSQL has no DROP VALUE for enum. Rebuild only when old IEDB label exists.
-- DROP TYPE uses RESTRICT, never CASCADE. Unexpected dependencies abort migration.
DO $$
DECLARE labels text[];
BEGIN
    SELECT array_agg(e.enumlabel::text ORDER BY e.enumsortorder) INTO labels
    FROM pg_enum e WHERE e.enumtypid = 'public.filetype'::regtype;
    IF labels = ARRAY['FASTQ_R1','FASTQ_R2','FASTA','IEDB']::text[] THEN
        ALTER TYPE public.filetype RENAME TO filetype_legacy_20261205;
        CREATE TYPE public.filetype AS ENUM ('FASTQ_R1','FASTQ_R2','FASTA');
        ALTER TABLE public.uploaded_files ALTER COLUMN file_type TYPE public.filetype
            USING (file_type::text::public.filetype);
        DROP TYPE public.filetype_legacy_20261205 RESTRICT;
    ELSIF labels IS DISTINCT FROM ARRAY['FASTQ_R1','FASTQ_R2','FASTA']::text[] THEN
        RAISE EXCEPTION 'Unexpected filetype enum labels: %', labels;
    END IF;
END $$;

-- Named constraints are replaced with the exact declarations in models.py.
ALTER TABLE public.analysis_runs
    DROP CONSTRAINT IF EXISTS ck_run_min_bq,
    DROP CONSTRAINT IF EXISTS ck_run_max_depth,
    ADD CONSTRAINT ck_run_min_bq CHECK (min_base_quality >= 0 AND min_base_quality <= 60),
    ADD CONSTRAINT ck_run_max_depth CHECK (max_depth >= 100 AND max_depth <= 100000),
    ALTER COLUMN min_base_quality SET DEFAULT 20,
    ALTER COLUMN max_depth SET DEFAULT 10000;
ALTER TABLE public.variant_filter_results
    DROP CONSTRAINT IF EXISTS ck_variant_filter_status,
    ADD CONSTRAINT ck_variant_filter_status CHECK (filter_status IN ('PASS','FILTERED'));
COMMIT;

\echo === SCHEMA AFTER MIGRATION ===
SELECT t.typname, e.enumlabel FROM pg_type t JOIN pg_enum e ON t.oid=e.enumtypid
JOIN pg_namespace n ON n.oid=t.typnamespace
WHERE n.nspname='public' AND t.typname IN ('runstatus','filetype') ORDER BY t.typname,e.enumsortorder;
SELECT conrelid::regclass AS table_name, conname, pg_get_constraintdef(oid) AS definition
FROM pg_constraint WHERE connamespace='public'::regnamespace AND contype='c' ORDER BY 1,2;
SELECT 'users' AS table_name, count(*) FROM public.users
UNION ALL SELECT 'user_profiles', count(*) FROM public.user_profiles
UNION ALL SELECT 'analysis_runs', count(*) FROM public.analysis_runs
UNION ALL SELECT 'uploaded_files', count(*) FROM public.uploaded_files
UNION ALL SELECT 'pipeline_logs', count(*) FROM public.pipeline_logs
UNION ALL SELECT 'variant_results', count(*) FROM public.variant_results
UNION ALL SELECT 'variant_filter_results', count(*) FROM public.variant_filter_results;
\echo === MIGRATION COMPLETE ===
