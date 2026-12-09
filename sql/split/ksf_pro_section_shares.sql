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
