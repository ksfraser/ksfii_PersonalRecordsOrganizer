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
