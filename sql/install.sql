-- =============================================================================
-- KSF Personal Records Organizer - shared Business Logic schema
--
-- Tables are identical between the FA advisor portal (ksfii_FA_PRO) and the WP
-- customer portal (ksfii_WP_PRO). Table names use the hardcoded `0_` company
-- prefix convention; FA's db_import() resolves `0_` -> TB_PREF at runtime.
--
-- Two-layer encryption (LUKS-style for DB records):
--   Layer 1: per-section/field data encrypted with a random AES-256 data key
--   Layer 2: that data key wrapped (RSA-OAEP) per authorized recipient, incl
--            the app-owner master key so the owner can always decrypt
-- =============================================================================

-- Per-user RSA key pairs (public + encrypted-private).
CREATE TABLE IF NOT EXISTS `0_ksf_pro_user_keys` (
    id                     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id                VARCHAR(64)     NOT NULL,
    public_key             TEXT            NOT NULL,
    encrypted_private_key  TEXT            NULL,
    inactive               TINYINT(1)      NOT NULL DEFAULT 0,
    created_at             DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at             DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY unique_user_key (user_id),
    KEY idx_user_inactive (user_id, inactive)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- App-owner master (master-master) key row; public key added to every record.
CREATE TABLE IF NOT EXISTS `0_ksf_pro_master_key` (
    id                      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    public_key              TEXT            NOT NULL,
    encrypted_private_key   TEXT            NULL,
    inactive                TINYINT(1)      NOT NULL DEFAULT 0,
    created_at              DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at              DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Wrapped data keys: one row per (entity, field, recipient).
CREATE TABLE IF NOT EXISTS `0_ksf_pro_data_keys` (
    id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    entity_type     VARCHAR(32)     NOT NULL,
    entity_id       VARCHAR(64)     NOT NULL,
    field_name      VARCHAR(64)     NOT NULL,
    recipient_id    VARCHAR(64)     NOT NULL,
    wrapped_key     TEXT            NOT NULL,
    created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY unique_entity_field_recipient (entity_type, entity_id, field_name, recipient_id),
    KEY idx_entity (entity_type, entity_id),
    KEY idx_recipient (recipient_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Audit log for all encrypt/decrypt/key grant/revoke operations (PIPEDA).
CREATE TABLE IF NOT EXISTS `0_ksf_pro_encryption_audit` (
    id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    action          VARCHAR(32)     NOT NULL,
    actor_id        VARCHAR(64)     NOT NULL,
    entity_type     VARCHAR(32)     NULL,
    entity_id       VARCHAR(64)     NULL,
    field_name      VARCHAR(64)     NULL,
    ip_address      VARCHAR(45)     NULL,
    user_agent      VARCHAR(255)    NULL,
    created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,

    KEY idx_actor (actor_id, created_at),
    KEY idx_entity (entity_type, entity_id, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Section sharing grants (owner -> grantee, with PIPEDA consent timestamps).
CREATE TABLE IF NOT EXISTS `0_ksf_pro_section_shares` (
    id                INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    section_type      VARCHAR(32)     NOT NULL,
    section_id        VARCHAR(64)     NOT NULL,
    owner_user_id     VARCHAR(64)     NOT NULL,
    grantee_user_id   VARCHAR(64)     NOT NULL,
    permission        VARCHAR(16)     NOT NULL DEFAULT 'view',
    consent_given_at  DATETIME        NULL,
    consent_revoked_at DATETIME       NULL,
    created_at        DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at        DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY unique_section_share (section_type, section_id, owner_user_id, grantee_user_id),
    KEY idx_owner (owner_user_id),
    KEY idx_grantee (grantee_user_id),
    KEY idx_section (section_type, section_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Client data sections (each section is an encrypted record with its own key set).
CREATE TABLE IF NOT EXISTS `0_ksf_pro_sections` (
    id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_user_id  VARCHAR(64)     NOT NULL,
    section_type    VARCHAR(32)     NOT NULL,
    section_id      VARCHAR(64)     NOT NULL,
    title           VARCHAR(255)    NULL,
    created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY unique_section (client_user_id, section_type, section_id),
    KEY idx_client (client_user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Encrypted section payloads (the Layer-1 ciphertext + metadata).
CREATE TABLE IF NOT EXISTS `0_ksf_pro_section_data` (
    id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    section_type    VARCHAR(32)     NOT NULL,
    section_id      VARCHAR(64)     NOT NULL,
    field_name      VARCHAR(64)     NOT NULL,
    data            LONGTEXT        NOT NULL,
    created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY unique_section_field (section_type, section_id, field_name),
    KEY idx_section (section_type, section_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------------
-- Core entities (clients, normalized persons/organizations, cross-ref)
-- ---------------------------------------------------------------------------

-- Client master: one row per client/owner. user_id binds to the platform user
-- (WP wp_users.ID or FA debtor) — enforced by DI auth, not a hard DB FK, because
-- FA and WP user tables differ per portal.
CREATE TABLE IF NOT EXISTS `0_ksf_pro_clients` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id        VARCHAR(64)     NOT NULL COMMENT 'platform user id (WP user / FA debtor)',
    client_code    VARCHAR(32)     NULL COMMENT 'human-readable client code',
    advisor_user_id VARCHAR(64)    NULL COMMENT 'assigned advisor (WP user / FA user)',
    created_at     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY unique_client_user (user_id),
    KEY idx_advisor (advisor_user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Normalized person (advisor, beneficiary, owner, executor, lawyer, …)
CREATE TABLE IF NOT EXISTS `0_ksf_pro_persons` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_user_id VARCHAR(64)     NOT NULL COMMENT 'owning client',
    first_name     VARCHAR(100)    NULL,
    last_name      VARCHAR(100)    NULL,
    organization   VARCHAR(150)    NULL,
    email          VARCHAR(255)    NULL,
    phone          VARCHAR(50)     NULL,
    role           VARCHAR(50)     NULL COMMENT 'advisor|beneficiary|owner|executor|lawyer|doctor|accountant|notary|other',
    created_at     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    KEY idx_client (client_user_id),
    KEY idx_role (role)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Normalized organization (bank, insurer, employer, funeral home, …)
CREATE TABLE IF NOT EXISTS `0_ksf_pro_organizations` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_user_id VARCHAR(64)     NOT NULL COMMENT 'owning client',
    name           VARCHAR(200)    NOT NULL,
    type           VARCHAR(50)     NULL COMMENT 'bank|insurer|employer|funeral_home|tax_advisor|charity|utility|other',
    email          VARCHAR(255)    NULL,
    phone          VARCHAR(50)     NULL,
    address        VARCHAR(255)    NULL,
    created_at     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    KEY idx_client (client_user_id),
    KEY idx_type (type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Person cross-reference: links a person to a record/role for UI reuse
CREATE TABLE IF NOT EXISTS `0_ksf_pro_person_xref` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    person_id      INT UNSIGNED    NOT NULL,
    record_type    VARCHAR(32)     NOT NULL COMMENT 'e.g. key_contact, beneficiary, advisor',
    record_id      INT UNSIGNED    NOT NULL COMMENT 'id in the section table',
    created_at     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_xref_person FOREIGN KEY (person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE CASCADE,
    UNIQUE KEY unique_xref (person_id, record_type, record_id),
    KEY idx_record (record_type, record_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Free-text "Other Contractual Obligations" section
CREATE TABLE IF NOT EXISTS `0_ksf_pro_other_contractual_obligations` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED    NOT NULL,
    description    TEXT            NULL,
    document_location VARCHAR(255) NULL,
    notes          TEXT            NULL,
    created_at     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_oco_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------------
-- Section tables (one per xlsx tab). Each has client_id -> clients.id plus
-- section-specific person/organization FKs. fa_record_id / wp_record_id enable
-- cross-platform matching between the FA advisor portal and WP customer portal.
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `0_ksf_pro_basic_personal` (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id           INT UNSIGNED NOT NULL,
    full_legal_name     VARCHAR(200) NULL,
    date_of_birth       DATE NULL,
    place_of_birth      VARCHAR(200) NULL,
    sin                 VARCHAR(50) NULL,
    citizenship         VARCHAR(200) NULL,
    fa_record_id        INT UNSIGNED NULL,
    wp_record_id        INT UNSIGNED NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_bp_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    UNIQUE KEY unique_bp_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_family_contacts` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED NOT NULL,
    name           VARCHAR(200) NULL,
    relationship   VARCHAR(100) NULL,
    address        VARCHAR(255) NULL,
    phone          VARCHAR(50) NULL,
    email          VARCHAR(255) NULL,
    person_id      INT UNSIGNED NULL,
    fa_record_id   INT UNSIGNED NULL,
    wp_record_id   INT UNSIGNED NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_fc_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_fc_person FOREIGN KEY (person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_key_contacts` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED NOT NULL,
    name           VARCHAR(200) NULL,
    relationship   VARCHAR(100) NULL,
    address        VARCHAR(255) NULL,
    phone          VARCHAR(50) NULL,
    email          VARCHAR(255) NULL,
    contact_type   VARCHAR(50) NULL,
    person_id      INT UNSIGNED NULL,
    org_id         INT UNSIGNED NULL,
    fa_record_id   INT UNSIGNED NULL,
    wp_record_id   INT UNSIGNED NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_kc_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_kc_person FOREIGN KEY (person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE SET NULL,
    CONSTRAINT fk_kc_org FOREIGN KEY (org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_wills_poa` (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id           INT UNSIGNED NOT NULL,
    doc_type            VARCHAR(50) NULL,
    have_it             TINYINT(1) NOT NULL DEFAULT 0,
    doc_date            DATE NULL,
    location_original   VARCHAR(255) NULL,
    location_copies     VARCHAR(255) NULL,
    legal_type          VARCHAR(50) NULL,
    legal_rep_name      VARCHAR(200) NULL,
    legal_rep_email     VARCHAR(255) NULL,
    legal_rep_phone     VARCHAR(50) NULL,
    legal_rep_address   VARCHAR(255) NULL,
    legal_rep_firm      VARCHAR(200) NULL,
    legal_rep_person_id INT UNSIGNED NULL,
    fa_record_id        INT UNSIGNED NULL,
    wp_record_id        INT UNSIGNED NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_wp_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_wp_person FOREIGN KEY (legal_rep_person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_funeral_organ` (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id           INT UNSIGNED NOT NULL,
    arrangements_made   TINYINT(1) NOT NULL DEFAULT 0,
    funeral_home        VARCHAR(200) NULL,
    address             VARCHAR(255) NULL,
    phone               VARCHAR(50) NULL,
    email               VARCHAR(255) NULL,
    burial_instructions TEXT NULL,
    instructions_where  VARCHAR(255) NULL,
    funeral_home_org_id INT UNSIGNED NULL,
    fa_record_id        INT UNSIGNED NULL,
    wp_record_id        INT UNSIGNED NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_fo_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_fo_org FOREIGN KEY (funeral_home_org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_taxes` (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id           INT UNSIGNED NOT NULL,
    files_own_taxes     TINYINT(1) NOT NULL DEFAULT 0,
    tax_advisor_name    VARCHAR(200) NULL,
    address             VARCHAR(255) NULL,
    phone               VARCHAR(50) NULL,
    email               VARCHAR(255) NULL,
    docs_location       VARCHAR(255) NULL,
    tax_advisor_person_id INT UNSIGNED NULL,
    tax_advisor_org_id  INT UNSIGNED NULL,
    fa_record_id        INT UNSIGNED NULL,
    wp_record_id        INT UNSIGNED NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_tx_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_tx_person FOREIGN KEY (tax_advisor_person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE SET NULL,
    CONSTRAINT fk_tx_org FOREIGN KEY (tax_advisor_org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_military_service` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED NOT NULL,
    served         TINYINT(1) NOT NULL DEFAULT 0,
    country        VARCHAR(100) NULL,
    veteran_number VARCHAR(100) NULL,
    discharge_docs_location VARCHAR(255) NULL,
    fa_record_id   INT UNSIGNED NULL,
    wp_record_id   INT UNSIGNED NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_ms_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    UNIQUE KEY unique_ms_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_employment` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED NOT NULL,
    employer       VARCHAR(200) NULL,
    start_year     YEAR NULL,
    end_year       YEAR NULL,
    address        VARCHAR(255) NULL,
    phone          VARCHAR(50) NULL,
    email          VARCHAR(255) NULL,
    employer_org_id INT UNSIGNED NULL,
    fa_record_id   INT UNSIGNED NULL,
    wp_record_id   INT UNSIGNED NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_em_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_em_org FOREIGN KEY (employer_org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_volunteer` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED NOT NULL,
    organization   VARCHAR(200) NULL,
    start_year     YEAR NULL,
    end_year       YEAR NULL,
    address        VARCHAR(255) NULL,
    phone          VARCHAR(50) NULL,
    email          VARCHAR(255) NULL,
    organization_org_id INT UNSIGNED NULL,
    fa_record_id   INT UNSIGNED NULL,
    wp_record_id   INT UNSIGNED NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_vo_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_vo_org FOREIGN KEY (organization_org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_charitable_gifts` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED NOT NULL,
    charity        VARCHAR(200) NULL,
    address        VARCHAR(255) NULL,
    phone          VARCHAR(50) NULL,
    email          VARCHAR(255) NULL,
    info_location  VARCHAR(255) NULL,
    charity_org_id INT UNSIGNED NULL,
    fa_record_id   INT UNSIGNED NULL,
    wp_record_id   INT UNSIGNED NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_cg_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_cg_org FOREIGN KEY (charity_org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_bank_accounts` (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id           INT UNSIGNED NOT NULL,
    bank                VARCHAR(200) NULL,
    account_type        VARCHAR(100) NULL,
    account_number      VARCHAR(100) NULL,
    branch              VARCHAR(200) NULL,
    address             VARCHAR(255) NULL,
    phone               VARCHAR(50) NULL,
    email               VARCHAR(255) NULL,
    bank_org_id         INT UNSIGNED NULL,
    account_type_id     INT UNSIGNED NULL,
    fa_record_id        INT UNSIGNED NULL,
    wp_record_id        INT UNSIGNED NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_ba_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_ba_org FOREIGN KEY (bank_org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_investments` (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id           INT UNSIGNED NOT NULL,
    financial_company   VARCHAR(200) NULL,
    inv_type            VARCHAR(100) NULL,
    account_number      VARCHAR(100) NULL,
    address             VARCHAR(255) NULL,
    phone               VARCHAR(50) NULL,
    email               VARCHAR(255) NULL,
    info_location       VARCHAR(255) NULL,
    gift_or_inheritance VARCHAR(10) NULL,
    collateral          VARCHAR(100) NULL,
    advisor             VARCHAR(200) NULL,
    advisor_email       VARCHAR(255) NULL,
    lender              VARCHAR(200) NULL,
    lender_address      VARCHAR(255) NULL,
    lender_phone        VARCHAR(50) NULL,
    lender_email        VARCHAR(255) NULL,
    lender_type         VARCHAR(20) NULL COMMENT 'person|organization',
    lender_person_id    INT UNSIGNED NULL,
    lender_org_id       INT UNSIGNED NULL,
    company_org_id      INT UNSIGNED NULL,
    inv_type_id         INT UNSIGNED NULL,
    fa_record_id        INT UNSIGNED NULL,
    wp_record_id        INT UNSIGNED NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_inv_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_inv_lender_person FOREIGN KEY (lender_person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE SET NULL,
    CONSTRAINT fk_inv_lender_org FOREIGN KEY (lender_org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    CONSTRAINT fk_inv_company FOREIGN KEY (company_org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_real_estate` (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id           INT UNSIGNED NOT NULL,
    real_estate_type    VARCHAR(100) NULL,
    title_held_by       VARCHAR(100) NULL,
    address             VARCHAR(255) NULL,
    mortgage            VARCHAR(10) NULL,
    mortgage_held_by    VARCHAR(200) NULL,
    lender_address      VARCHAR(255) NULL,
    phone               VARCHAR(50) NULL,
    email               VARCHAR(255) NULL,
    mortgage_location   VARCHAR(255) NULL,
    deed_location       VARCHAR(255) NULL,
    prop_insurance_docs VARCHAR(255) NULL,
    land_surveys        VARCHAR(255) NULL,
    tax_receipts        VARCHAR(255) NULL,
    leases              VARCHAR(255) NULL,
    accounting_docs     VARCHAR(255) NULL,
    title_held_person_id INT UNSIGNED NULL,
    lender_org_id       INT UNSIGNED NULL,
    property_type_id    INT UNSIGNED NULL,
    fa_record_id        INT UNSIGNED NULL,
    wp_record_id        INT UNSIGNED NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_re_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_re_person FOREIGN KEY (title_held_person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE SET NULL,
    CONSTRAINT fk_re_lender_org FOREIGN KEY (lender_org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_personal_property_categories` (
    id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_personal_property` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED NOT NULL,
    prop_type      VARCHAR(100) NULL,
    item           VARCHAR(200) NULL,
    model          VARCHAR(100) NULL,
    own_or_lease   VARCHAR(20) NULL,
    legal_doc      VARCHAR(255) NULL,
    reg_location   VARCHAR(255) NULL,
    ins_loc        VARCHAR(255) NULL,
    bill_sale_loc  VARCHAR(255) NULL,
    category_id    INT UNSIGNED NULL,
    fa_record_id   INT UNSIGNED NULL,
    wp_record_id   INT UNSIGNED NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_pp_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_pp_category FOREIGN KEY (category_id) REFERENCES `0_ksf_pro_personal_property_categories`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_digital_assets` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED NOT NULL,
    manager        VARCHAR(200) NULL,
    location       VARCHAR(255) NULL,
    url_or_file    VARCHAR(255) NULL,
    user_keyfile   VARCHAR(200) NULL,
    password_hint  VARCHAR(255) NULL,
    fa_record_id   INT UNSIGNED NULL,
    wp_record_id   INT UNSIGNED NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_da_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_email_accounts` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED NOT NULL,
    service        VARCHAR(200) NULL,
    user_email     VARCHAR(255) NULL,
    password_hint  VARCHAR(255) NULL,
    fa_record_id   INT UNSIGNED NULL,
    wp_record_id   INT UNSIGNED NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_ea_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_scheduled_payments` (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id           INT UNSIGNED NOT NULL,
    pay_type            VARCHAR(100) NULL,
    paid_to             VARCHAR(200) NULL,
    automatic           TINYINT(1) NOT NULL DEFAULT 0,
    address             VARCHAR(255) NULL,
    phone               VARCHAR(50) NULL,
    email               VARCHAR(255) NULL,
    account_number      VARCHAR(100) NULL,
    amount              VARCHAR(50) NULL,
    due_date            VARCHAR(100) NULL,
    paid_to_person_id   INT UNSIGNED NULL,
    paid_to_org_id      INT UNSIGNED NULL,
    frequency_type_id   INT UNSIGNED NULL,
    fa_record_id        INT UNSIGNED NULL,
    wp_record_id        INT UNSIGNED NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_sp_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_sp_person FOREIGN KEY (paid_to_person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE SET NULL,
    CONSTRAINT fk_sp_org FOREIGN KEY (paid_to_org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_debtors_creditors` (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id           INT UNSIGNED NOT NULL,
    row_type            VARCHAR(20) NOT NULL COMMENT 'creditor|debtor',
    party               VARCHAR(200) NULL,
    contact             VARCHAR(200) NULL,
    address             VARCHAR(255) NULL,
    phone               VARCHAR(50) NULL,
    email               VARCHAR(255) NULL,
    account_number      VARCHAR(100) NULL,
    amount              VARCHAR(50) NULL,
    date_of_loan        DATE NULL,
    doc_location        VARCHAR(255) NULL,
    party_person_id     INT UNSIGNED NULL,
    party_org_id        INT UNSIGNED NULL,
    debt_type_id        INT UNSIGNED NULL,
    fa_record_id        INT UNSIGNED NULL,
    wp_record_id        INT UNSIGNED NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_dc_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_dc_person FOREIGN KEY (party_person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE SET NULL,
    CONSTRAINT fk_dc_org FOREIGN KEY (party_org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_insurance` (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id           INT UNSIGNED NOT NULL,
    ins_type            VARCHAR(100) NULL,
    advisor             VARCHAR(200) NULL,
    insurance_company   VARCHAR(200) NULL,
    policy_number       VARCHAR(100) NULL,
    address             VARCHAR(255) NULL,
    phone               VARCHAR(50) NULL,
    email               VARCHAR(255) NULL,
    advisor_phone       VARCHAR(50) NULL,
    advisor_email       VARCHAR(255) NULL,
    policy_location     VARCHAR(255) NULL,
    beneficiary         VARCHAR(200) NULL,
    beneficiary_phone   VARCHAR(50) NULL,
    beneficiary_email   VARCHAR(255) NULL,
    advisor_person_id   INT UNSIGNED NULL,
    advisor_org_id      INT UNSIGNED NULL,
    company_org_id      INT UNSIGNED NULL,
    ins_type_id         INT UNSIGNED NULL,
    beneficiary_person_id INT UNSIGNED NULL,
    fa_record_id        INT UNSIGNED NULL,
    wp_record_id        INT UNSIGNED NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_in_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_in_advisor_person FOREIGN KEY (advisor_person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE SET NULL,
    CONSTRAINT fk_in_advisor_org FOREIGN KEY (advisor_org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    CONSTRAINT fk_in_company FOREIGN KEY (company_org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    CONSTRAINT fk_in_beneficiary FOREIGN KEY (beneficiary_person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Reference tables
CREATE TABLE IF NOT EXISTS `0_ksf_pro_account_types` (
    id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_investment_types` (
    id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_property_types` (
    id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_frequency_types` (
    id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_debt_types` (
    id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `0_ksf_pro_insurance_types` (
    id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

