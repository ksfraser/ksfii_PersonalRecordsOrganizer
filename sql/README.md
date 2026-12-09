# SQL schema definitions

One `.sql` file per table. Table names use the hardcoded `0_` company prefix convention
(FA's `db_import()` resolves `0_` → `TB_PREF` at runtime). Shared by FA and WP portals so
tables stay identical across both.
