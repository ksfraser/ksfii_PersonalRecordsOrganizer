# Ksfraser\PRO\ — Business Logic source

Platform-agnostic business logic, DTOs, table/schema definitions, and services shared
between the FA advisor portal (`ksfii_FA_PRO`) and WP customer portal (`ksfii_WP_PRO`).

PSR-4 autoload: `Ksfraser\PRO\` → `src/`

Platform-specific I/O (FA `db_query`, WordPress `wp_*`) and user auth are injected at the
consumer level via DI — never hardcoded here.
