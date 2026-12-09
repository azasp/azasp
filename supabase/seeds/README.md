# MyTracker reference data seed

Run `supabase/seeds/20261209_reference_masters.sql` after applying the schema migrations.

This seed contains the 132 global reference rows currently present in live `public.masters` (classes, reasons, rewards, items, medicines, rate and legacy category options).

The script is idempotent by `(kind, name)`: it inserts missing rows and does not overwrite customized values already present. It intentionally does not seed `expense_categories` or `expense_subcategories`, because those tables are user-owned and their rows must remain scoped to each user.

For a full local reset/restore, take a database backup first and validate the resulting master counts by kind.
