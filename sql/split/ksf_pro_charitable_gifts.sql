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
