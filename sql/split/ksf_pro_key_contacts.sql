CREATE TABLE IF NOT EXISTS `0_ksf_pro_key_contacts` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED NOT NULL,
    name           VARCHAR(200) NULL,
    relationship   VARCHAR(100) NULL,
    address        VARCHAR(255) NULL,
    phone          VARCHAR(50) NULL,
    email          VARCHAR(255) NULL,
    contact_type   VARCHAR(50) NULL,
    person_id      INT UNSIGNED NULL,
    org_id         INT UNSIGNED NULL,
    fa_record_id   INT UNSIGNED NULL,
    wp_record_id   INT UNSIGNED NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_kc_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_kc_person FOREIGN KEY (person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE SET NULL,
    CONSTRAINT fk_kc_org FOREIGN KEY (org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
