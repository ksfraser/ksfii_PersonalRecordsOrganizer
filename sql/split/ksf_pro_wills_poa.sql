CREATE TABLE IF NOT EXISTS `0_ksf_pro_wills_poa` (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id           INT UNSIGNED NOT NULL,
    doc_type            VARCHAR(50) NULL,
    have_it             TINYINT(1) NOT NULL DEFAULT 0,
    doc_date            DATE NULL,
    location_original   VARCHAR(255) NULL,
    location_copies     VARCHAR(255) NULL,
    legal_type          VARCHAR(50) NULL,
    legal_rep_name      VARCHAR(200) NULL,
    legal_rep_email     VARCHAR(255) NULL,
    legal_rep_phone     VARCHAR(50) NULL,
    legal_rep_address   VARCHAR(255) NULL,
    legal_rep_firm      VARCHAR(200) NULL,
    legal_rep_person_id INT UNSIGNED NULL,
    fa_record_id        INT UNSIGNED NULL,
    wp_record_id        INT UNSIGNED NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_wp_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_wp_person FOREIGN KEY (legal_rep_person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
