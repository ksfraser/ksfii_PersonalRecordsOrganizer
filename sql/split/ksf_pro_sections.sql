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
