# KSF Personal Records Organizer - Business Logic (BL) Package

## Purpose

Shared, platform-agnostic business logic consumed by:
- `ksfii_FA_PRO` — FrontAccounting advisor portal
- `ksfii_WP_PRO` — WordPress customer portal

This package defines the schema, tables, DTOs, and business logic common to both portals.
Platform-specific I/O (FA `db_query` / WordPress `wp_*`) and user auth are injected at the
consumer level via DI — never hardcoded here.

## Namespace

`Ksfraser\PRO\` (PSR-4, maps to `src/`)

## Packagist

`ksfraser/ksfii-pro`
