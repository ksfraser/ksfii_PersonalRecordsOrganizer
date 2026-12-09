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
