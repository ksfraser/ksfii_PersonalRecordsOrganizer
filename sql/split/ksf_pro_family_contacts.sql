CREATE TABLE IF NOT EXISTS `0_ksf_pro_family_contacts` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED NOT NULL,
    name           VARCHAR(200) NULL,
    relationship   VARCHAR(100) NULL,
    address        VARCHAR(255) NULL,
    phone          VARCHAR(50) NULL,
    email          VARCHAR(255) NULL,
    person_id      INT UNSIGNED NULL,
    fa_record_id   INT UNSIGNED NULL,
    wp_record_id   INT UNSIGNED NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_fc_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_fc_person FOREIGN KEY (person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
