# FK Analysis — ksfii_pro schema (Personal Records Organizer)

Source of truth for the tab→table mapping: `Personal-Records-Organizer.ods` / `.xlsx`
(18 sheets incl. Summary). Each sheet = one UI twistie/accordion section; each sheet's
blocks = DB tables.

## 1. Sheet → UI section → DB table mapping

| Sheet (xlsx tab) | UI section (twistie) | DB table(s) | Notes |
|---|---|---|---|
| Summary | (meta — client header) | `0_ksf_pro_clients` | client master, owner user |
| Basic Personal | Basic Personal | `0_ksf_pro_basic_personal` | 1:1 with client |
| Immediate Family | Family Contacts | `0_ksf_pro_family_contacts` | N per client |
| Key Contacts | Key Contacts | `0_ksf_pro_key_contacts` | N per client |
| Wills and POA | Wills & POA | `0_ksf_pro_wills_poa` | N per client |
| Funeral and Organ | Funeral & Organ Donation | `0_ksf_pro_funeral_organ` | 1 per client |
| Taxes | Taxes | `0_ksf_pro_taxes` | 1 per client |
| Military Service | Military Service | `0_ksf_pro_military_service` | 1 per client |
| Employment | Employment | `0_ksf_pro_employment` | N per client |
| Volunteer | Volunteer Work (+ Charitable Gifts) | `0_ksf_pro_volunteer`, `0_ksf_pro_charitable_gifts` | N per client |
| Bank Accounts and Investments | Bank Accounts / Investments | `0_ksf_pro_bank_accounts`, `0_ksf_pro_investments` | N per client |
| Real Estate | Real Estate | `0_ksf_pro_real_estate` | N per client |
| Personal Propery | Personal Property (vehicles, jewelry, valuables) | `0_ksf_pro_personal_property` | N per client |
| Digital Assets | Digital Assets (passwords, online, email) | `0_ksf_pro_digital_assets`, `0_ksf_pro_email_accounts` | N per client |
| Scheduled Payments | Scheduled Payments (+ Memberships, Subscriptions) | `0_ksf_pro_scheduled_payments` | N per client |
| Debtors and Creditors | Debtors & Creditors | `0_ksf_pro_debtors_creditors` | N per client (creditor + debtor rows) |
| Insurance | Insurance | `0_ksf_pro_insurance` | N per client |

Normalized / cross-cutting:
- `0_ksf_pro_persons` — normalized person (advisor, beneficiary, owner, executor, lawyer, …)
- `0_ksf_pro_organizations` — normalized org (bank, insurance co, employer, funeral home, …)
- `0_ksf_pro_person_xref` — person↔record/role links
- `0_ksf_pro_other_contractual_obligations` — free-text obligations section

System:
- `0_ksf_pro_user_keys`, `0_ksf_pro_master_key`, `0_ksf_pro_data_keys`, `0_ksf_pro_encryption_audit`
- `0_ksf_pro_section_shares` (owner→grantee, PIPEDA consent)
- `0_ksf_pro_sections`, `0_ksf_pro_section_data` (encrypted section payloads)

## 2. Foreign-key potential (candidate constraints)

All `client_id` columns reference `0_ksf_pro_clients.id`. All `user_id` columns reference
the platform users table (WP `wp_users.ID` / FA debtor/branch — resolved by the DI adapter,
not a hard DB FK, because FA/WP user tables differ per portal).

### Core
| Column | References | On delete | Rationale |
|---|---|---|---|
| `0_ksf_pro_*.client_id` | `0_ksf_pro_clients.id` | CASCADE | Section rows belong to a client |
| `0_ksf_pro_clients.user_id` | platform users | (none, app-managed) | FA debtor / WP user — different schemas |

### Normalized persons / organizations
| Column | References | On delete | Rationale |
|---|---|---|---|
| `0_ksf_pro_person_xref.person_id` | `0_ksf_pro_persons.id` | CASCADE | person links to records |
| `0_ksf_pro_persons.*` | — | — | standalone normalized entity |
| `0_ksf_pro_organizations.*` | — | — | standalone normalized entity |

### Per-section FKs (candidate)
| Table | Column | References | On delete |
|---|---|---|---|
| `0_ksf_pro_family_contacts` | `person_id` | `0_ksf_pro_persons.id` | SET NULL |
| `0_ksf_pro_key_contacts` | `person_id` | `0_ksf_pro_persons.id` | SET NULL |
| `0_ksf_pro_key_contacts` | `org_id` | `0_ksf_pro_organizations.id` | SET NULL |
| `0_ksf_pro_wills_poa` | `legal_rep_person_id` | `0_ksf_pro_persons.id` | SET NULL |
| `0_ksf_pro_funeral_organ` | `funeral_home_org_id` | `0_ksf_pro_organizations.id` | SET NULL |
| `0_ksf_pro_taxes` | `tax_advisor_person_id` / `org_id` | persons / organizations | SET NULL |
| `0_ksf_pro_employment` | `employer_org_id` | `0_ksf_pro_organizations.id` | SET NULL |
| `0_ksf_pro_volunteer` | `organization_org_id` | `0_ksf_pro_organizations.id` | SET NULL |
| `0_ksf_pro_charitable_gifts` | `charity_org_id` | `0_ksf_pro_organizations.id` | SET NULL |
| `0_ksf_pro_bank_accounts` | `bank_org_id`, `account_type_id` | organizations / account_types | SET NULL |
| `0_ksf_pro_investments` | `financial_company_org_id`, `lender_person_id`, `lender_org_id`, `investment_type_id` | org/persons/types | SET NULL |
| `0_ksf_pro_real_estate` | `title_held_by_person_id`, `mortgage_lender_org_id`, `property_type_id` | persons/org/types | SET NULL |
| `0_ksf_pro_personal_property` | `category_id` | `0_ksf_pro_personal_property_categories` | SET NULL |
| `0_ksf_pro_scheduled_payments` | `paid_to_person_id`, `paid_to_org_id`, `frequency_type_id` | persons/org/types | SET NULL |
| `0_ksf_pro_debtors_creditors` | `party_person_id`, `party_org_id`, `debt_type_id` | persons/org/types | SET NULL |
| `0_ksf_pro_insurance` | `advisor_person_id`, `advisor_org_id`, `insurance_company_org_id`, `insurance_type_id`, `beneficiary_person_id` | persons/org/types | SET NULL |

### Sharing / encryption
| Table | Column | References | On delete |
|---|---|---|---|
| `0_ksf_pro_section_shares` | `owner_user_id` / `grantee_user_id` | platform users | CASCADE |
| `0_ksf_pro_section_shares` | `section_type`/`section_id` | the section's table (conceptual) | CASCADE |
| `0_ksf_pro_user_keys` | `user_id` | platform users | CASCADE |
| `0_ksf_pro_data_keys` | `recipient_id` | `0_ksf_pro_user_keys.user_id` or `'master'` | CASCADE |
| `0_ksf_pro_encryption_audit` | `actor_id` | platform users | SET NULL |

### Dual-reference pattern (Investments lender)
`0_ksf_pro_investments.lender` may be a person OR an organization:
- `lender_type` ∈ {`person`,`organization`}
- `lender_person_id` → `0_ksf_pro_persons.id` (only when `lender_type='person'`)
- `lender_org_id` → `0_ksf_pro_organizations.id` (only when `lender_type='organization'`)
Exactly one of the two is populated; the other is NULL. Application enforces this (not a single DB CHECK, because MySQL 5.7 CHECK is not enforced).

## 3. FKs NOT added by default (and why)

- **client_id → clients**: strong candidate, but `CREATE TABLE IF NOT EXISTS` is used so adding FKs on an already-deployed DB is a no-op / requires a migration. FKs are documented here; add via `ALTER TABLE ... ADD CONSTRAINT` in a migration once the dev DB is clean.
- **user_id → platform users**: FA and WP use different user tables (`0_users` vs `wp_users`), so a hard DB FK is not portable. Enforced by the DI auth layer instead.
- **section_shares.section_id → section table**: section rows live in many different tables; a single FK column can't reference all. Enforced by application logic + `section_type` discriminator.

## 4. Recommended migration order (if adding FKs)

1. `0_ksf_pro_clients` (root)
2. `0_ksf_pro_persons`, `0_ksf_pro_organizations`, `0_ksf_pro_person_xref`
3. Each `0_ksf_pro_<section>` table (all depend only on `clients`)
4. `0_ksf_pro_section_shares`, `0_ksf_pro_*_keys`, audit tables (last)

## 5. Integration-test environments

| Portal | Env | Port | Purpose | DB adapter |
|---|---|---|---|---|
| FrontAccounting (advisor) | `ksf_fa` | 8080 / 8081 | advisor reviews client records | `FaDbAdapter` (db_*) |
| WordPress (client) | `ksfii_app` | 8090 / 8091 | client accesses own records | `WPDbAdapter` ($wpdb) |

Both portals must see **identical tables** (`0_ksf_pro_*`) so a record encrypted in one is
decryptable in the other, provided the user has a wrapped data key (incl. the app-owner
master key for emergency access).
