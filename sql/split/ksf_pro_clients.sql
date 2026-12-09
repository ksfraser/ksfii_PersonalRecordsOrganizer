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
