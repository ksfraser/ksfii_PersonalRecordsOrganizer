CREATE TABLE IF NOT EXISTS `0_ksf_pro_digital_assets` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED NOT NULL,
    manager        VARCHAR(200) NULL,
    location       VARCHAR(255) NULL,
    url_or_file    VARCHAR(255) NULL,
    user_keyfile   VARCHAR(200) NULL,
    password_hint  VARCHAR(255) NULL,
    fa_record_id   INT UNSIGNED NULL,
    wp_record_id   INT UNSIGNED NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_da_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
