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
