CREATE TABLE IF NOT EXISTS `0_ksf_pro_taxes` (
    id                  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id           INT UNSIGNED NOT NULL,
    files_own_taxes     TINYINT(1) NOT NULL DEFAULT 0,
    tax_advisor_name    VARCHAR(200) NULL,
    address             VARCHAR(255) NULL,
    phone               VARCHAR(50) NULL,
    email               VARCHAR(255) NULL,
    docs_location       VARCHAR(255) NULL,
    tax_advisor_person_id INT UNSIGNED NULL,
    tax_advisor_org_id  INT UNSIGNED NULL,
    fa_record_id        INT UNSIGNED NULL,
    wp_record_id        INT UNSIGNED NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_tx_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_tx_person FOREIGN KEY (tax_advisor_person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE SET NULL,
    CONSTRAINT fk_tx_org FOREIGN KEY (tax_advisor_org_id) REFERENCES `0_ksf_pro_organizations`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
