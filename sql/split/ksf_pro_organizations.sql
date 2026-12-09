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
