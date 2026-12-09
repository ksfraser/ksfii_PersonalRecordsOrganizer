CREATE TABLE IF NOT EXISTS `0_ksf_pro_military_service` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED NOT NULL,
    served         TINYINT(1) NOT NULL DEFAULT 0,
    country        VARCHAR(100) NULL,
    veteran_number VARCHAR(100) NULL,
    discharge_docs_location VARCHAR(255) NULL,
    fa_record_id   INT UNSIGNED NULL,
    wp_record_id   INT UNSIGNED NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_ms_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    UNIQUE KEY unique_ms_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
