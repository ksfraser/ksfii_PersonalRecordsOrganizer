CREATE TABLE IF NOT EXISTS `0_ksf_pro_master_key` (
    id                      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    public_key              TEXT            NOT NULL,
    encrypted_private_key   TEXT            NULL,
    inactive                TINYINT(1)      NOT NULL DEFAULT 0,
    created_at              DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at              DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Wrapped data keys: one row per (entity, field, recipient).
