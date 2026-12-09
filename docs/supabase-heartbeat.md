# Supabase rotating heartbeat

The GitHub Actions workflow `.github/workflows/supabase-heartbeat.yml` sends one lightweight, read-only PostgREST request per hour. It rotates across the currently anon-SELECT-granted tables so successive runs do not repeatedly target the same table.

## Required repository secrets

Configure these under **Settings → Secrets and variables → Actions → Repository secrets**:

- `SUPABASE_URL`: the Supabase project API URL.
- `SUPABASE_ANON_KEY`: the legacy anon key for this project. Do not use a service-role key.

## Safety and behavior

- Runs hourly at minute 23 UTC and can also be started manually.
- Rotates one table per workflow run using the GitHub run number.
- Uses HTTP HEAD with `select=id&limit=1`; no records are downloaded or logged.
- Uses only tables that currently grant SELECT to the `anon` role; Row Level Security remains enabled.
- It deliberately does not use the service-role key or bypass RLS to access private tables.
- Current rotation set: `entries`, `expense_categories`, `expense_category_links`, `expense_import_batches`, `expense_subcategories`, `expense_subcategory_links`, `expenses`, `kids`, `masters`, `profiles`, and `saved_expense_filters`.

This is a best-effort activity signal, not a guarantee against Supabase Free-plan pausing. Scheduled GitHub Actions can be delayed, disabled, or fail, and Supabase does not guarantee that synthetic requests prevent inactivity pausing. Check the Actions run history and Supabase project status periodically.
