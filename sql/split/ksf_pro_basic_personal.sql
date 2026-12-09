CREATE TABLE IF NOT EXISTS `0_ksf_pro_basic_personal` (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id           INT UNSIGNED NOT NULL,
    full_legal_name     VARCHAR(200) NULL,
    date_of_birth       DATE NULL,
    place_of_birth      VARCHAR(200) NULL,
    sin                 VARCHAR(50) NULL,
    citizenship         VARCHAR(200) NULL,
    fa_record_id        INT UNSIGNED NULL,
    wp_record_id        INT UNSIGNED NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_bp_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    UNIQUE KEY unique_bp_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
