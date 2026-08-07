# Estate Planning Manager: Modular Data & FrontAccounting CRM Integration

> **⚠️ SUITECRM INTEGRATION DEPRECATED**
> As of 2026-08-06 the SuiteCRM synchronization layer is **deprecated** and will be
> removed. CRM functionality is moving into FrontAccounting via the **`ksf_FA_CRM`**
> module (FA UI/hooks) backed by the `ksf_crm` business-logic repository, following the
> standard `ksf_<module>` (logic) / `ksf_FA_<module>` (FA UI) pattern. New work targets
> FrontAccounting as the system of record; WordPress remains the client-facing UI.
> See `Migration` section (§5) for the cut-over path.

---

## 1. Business Requirements

### 1.1. Centralized, Modular Data Management
- All estate planning data (bank accounts, investments, real estate, insurance, etc.) must be stored in modular, reusable custom tables in WordPress.
- Data structures must be generic and portable, supporting future integration with other platforms (e.g., FrontAccounting).

### 1.2. Cross-Platform Data Synchronization
- The system must support two-way synchronization between WordPress and **FrontAccounting (via `ksf_FA_CRM`)**, ensuring that records are matched and updated across both systems.
- Each WordPress record must be able to reference its corresponding FrontAccounting record (via `fa_record_id`), and vice versa (via `wp_record_id` in FrontAccounting).
- *(Deprecated)* Historical SuiteCRM sync used `suitecrm_guid` / `wp_record_id` (SuiteCRM side). Do **not** add new SuiteCRM dependencies.
- The architecture must allow for future integration with other systems with minimal changes.

### 1.3. Secure Sharing and Collaboration
- Users must be able to share specific sections of their data with others, with granular permission controls.
- Sharing/invite logic must sync invited users as **FrontAccounting CRM contacts or leads** (via `ksf_FA_CRM`), storing the FA contact/lead ID in the WordPress database.
- *(Deprecated)* The prior implementation synced invited users as SuiteCRM contacts/leads.

### 1.4. Compliance and Maintainability
- The codebase must be modular, maintainable, and compatible with static analysis tools (e.g., Intelephense).
- All major WordPress functions and classes must have stubs to prevent static analysis errors.
- The system must be easily testable, with unit and integration tests for all major components.

---

## 2. Functional Requirements

### 2.1. Modular Table Classes
- Each data table (both selector and user data) must have its own PHP class implementing a common interface (`TableInterface`).
- Each class must provide:
  - `create($charset_collate)`: Creates the table with all required fields, including cross-system record IDs.
  - `populate($charset_collate)`: Populates the table with default data (if applicable).
- All table classes must be registered in a central `TableFactory` for automatic creation and population.

### 2.2. Cross-System Fields
- All user data tables must include:
  - `fa_record_id` (FrontAccounting CRM record reference; replaces deprecated `suitecrm_guid`)
  - `wp_record_id` (FrontAccounting → WordPress reference)
- Selector tables do not require cross-system fields.
- *(Deprecated)* `suitecrm_guid` is retained in schema only for backward compatibility during migration (§5) and must not be written to by new code.

### 2.3. Data Synchronization Logic
- The system must provide robust sync logic:
  - Push new/updated records from WordPress to **FrontAccounting via `ksf_FA_CRM`**.
  - Pull updates from FrontAccounting and create suggested updates in WordPress.
  - Log all sync operations and errors.
  - Support background and scheduled sync jobs.
- Invited users must be synced as **FrontAccounting CRM** contacts or leads, and their FA IDs stored in the WP database.
- *(Deprecated)* The SuiteCRM push/pull adapters are frozen; new adapters target `ksf_FA_CRM`.

### 2.4. Sharing and Permissions
- The sharing/invite system must:
  - Allow users to invite others to view or edit specific sections.
  - Store sharing permissions and invite status in a dedicated table (`epm_share_invites`), including **FrontAccounting CRM** contact/lead IDs.
  - Sync invited users with **FrontAccounting CRM** as contacts/leads.

### 2.5. Static Analysis Compatibility
- Provide a `wp-stubs.php` file with stubs for all major WordPress functions and classes, including a comprehensive `wpdb` class, to silence static analysis errors.

### 2.6. User/Admin Features
- Password masking, PDF generation, and user/admin screens must be implemented and tested.
- All features must work seamlessly with the modular data structure.

### 2.7. Normalized Person/Contact Architecture
- All person-like data (advisor, beneficiary, owner, etc.) is now stored in a single normalized table: `epm_persons`.
- User data tables reference people via foreign keys (`beneficiary_person_id`, `advisor_person_id`, `owner_person_id`, etc.).
- The `epm_person_xref` table links persons to records/roles for cross-reference and UI support.
- Privacy is enforced: users cannot access or select contacts from other users.
- UI must support auto-fill and person reuse (dropdowns for existing persons, no duplicate entry).
- Person data is validated (email with DNS check, international phone support) both frontend and backend.

### 2.8. Normalized Organization/Institute Architecture
- All organization/institute data (e.g., payees, banks, utilities) is stored in a single normalized table: `epm_organizations`.
- User data tables reference organizations via foreign keys (`paid_to_org_id`, etc.).
- UI must support organization reuse and auto-fill.
- Organization data is validated (email with DNS check, international phone support) both frontend and backend.
- Privacy is enforced: users cannot access or select organizations from other users.

### 2.9. DRY Field Definitions (Single Source of Truth)
- All field definitions for each section must be centralized in the corresponding model class via a static `getFieldDefinitions()` method.
- All other code (views, shortcodes, DB table creation scripts, etc.) must reference this single source of truth.
- Automated tests must verify that the model, view, and DB schema are consistent for all field definitions in every section.

### 2.10. Other Contractual Obligations Section
- The system must include a section for "Other Contractual Obligations" with description, document location, and notes.
- Data stored in `epm_other_contractual_obligations` with cross-system fields (`fa_record_id`, `wp_record_id`, `client_id`).
- Accessible via UI with unified save/edit. Unit tests verify table creation, model logic, and UI integration.

---

## 3. Unit and Integration Test Requirements

### 3.1. Table Classes
- Each modular table class must have unit tests verifying table creation (schema matches requirements, including record-ID fields) and default data population.

### 3.2. Data Sync Logic
- Unit and integration tests must verify:
  - Correct creation, update, and deletion of records in both WordPress and **FrontAccounting (via `ksf_FA_CRM`)**.
  - Proper handling of cross-system record IDs (`fa_record_id` / `wp_record_id`).
  - Accurate logging of sync operations and errors.
  - Correct creation of suggested updates when FA data differs from WordPress.
- *(Deprecated)* SuiteCRM sync tests are frozen; new tests target the FA CRM adapter.

### 3.3. Sharing/Invite Logic
- Tests must verify invited users are correctly synced as **FrontAccounting CRM** contacts/leads, with FA IDs stored in `epm_share_invites`, and permissions/statuses enforced.

### 3.4. Static Analysis
- The codebase must pass static analysis (e.g., Intelephense) with no missing function/class errors.

---

## 4. Extensibility & Future-Proofing
- The modular table and sync architecture must allow for easy addition of new platforms (e.g., FrontAccounting) by:
  - Adding new record-ID fields as needed.
  - Implementing new sync adapters (target: `ksf_FA_CRM`) without changing the core data model.
- All business logic must remain platform-agnostic and reusable.
- Estate *calculation* logic (probate, estate tax, beneficiary analysis, wealth transfer) has moved to the standalone `ksf_estate` repository and the FA UI to `ksf_FA_estate` — see §5.

---

## 5. Migration: SuiteCRM → FrontAccounting CRM

| Item | Deprecated (SuiteCRM) | Target (FrontAccounting) |
|------|----------------------|--------------------------|
| Module | SuiteCRM custom module | `ksf_FA_CRM` (FA UI/hooks) |
| Logic repo | (embedded in PRO) | `ksf_crm` (business logic) |
| Record link field | `suitecrm_guid` | `fa_record_id` |
| WP→CRM sync | SuiteCRM push adapter | `ksf_FA_CRM` adapter |
| Invite contacts | SuiteCRM contacts/leads | FA CRM contacts/leads |
| Estate calculations | (was in ksfii_app shared-libraries) | `ksf_estate` + `ksf_FA_estate` |

**Cut-over steps**
1. Stand up `ksf_FA_CRM` / `ksf_crm` and `ksf_estate` / `ksf_FA_estate` repos (BABOK docs per repo).
2. Freeze new SuiteCRM writes; add read-only `suitecrm_guid` back-fill job.
3. Build `fa_record_id` sync adapter; backfill from existing WordPress records.
4. Switch invite/sharing to FA CRM contacts.
5. Remove SuiteCRM adapters after parity sign-off.

---

**End of Requirements Document**
