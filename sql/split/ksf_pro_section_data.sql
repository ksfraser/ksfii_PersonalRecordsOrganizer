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
