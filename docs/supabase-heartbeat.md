# Supabase rotating heartbeat

The GitHub Actions workflow `.github/workflows/supabase-heartbeat.yml` sends one lightweight, read-only PostgREST request per hour. It rotates across the currently public-key-readable tables so successive runs target different tables.

## Configuration

The workflow checks out the repository and reads `SUPABASE_URL` and `SUPABASE_KEY` from the existing root `config.js`. No duplicate GitHub Actions secrets are required.

The key must be a Supabase publishable key (preferred) or legacy anon key. Never put a service-role or secret key in this public client configuration.

## Safety and behavior

- Runs hourly at minute 23 UTC and can also be started manually.
- Rotates one table per workflow run using the GitHub run number.
- Uses HTTP HEAD with `select=id&limit=1`; no records are downloaded.
- Uses only tables that currently grant SELECT to the anon role; Row Level Security remains enabled.
- Does not use a service-role key or bypass RLS.
- Rotation set: `entries`, `expense_categories`, `expense_category_links`, `expense_import_batches`, `expense_subcategories`, `expense_subcategory_links`, `expenses`, `kids`, `masters`, `profiles`, and `saved_expense_filters`.

This is a best-effort activity signal, not a guarantee against Supabase Free-plan pausing. Scheduled GitHub Actions can be delayed, disabled, or fail, and Supabase does not guarantee that synthetic requests prevent inactivity pausing.
