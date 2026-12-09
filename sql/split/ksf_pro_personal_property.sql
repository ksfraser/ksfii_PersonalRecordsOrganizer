CREATE TABLE IF NOT EXISTS `0_ksf_pro_personal_property` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED NOT NULL,
    prop_type      VARCHAR(100) NULL,
    item           VARCHAR(200) NULL,
    model          VARCHAR(100) NULL,
    own_or_lease   VARCHAR(20) NULL,
    legal_doc      VARCHAR(255) NULL,
    reg_location   VARCHAR(255) NULL,
    ins_loc        VARCHAR(255) NULL,
    bill_sale_loc  VARCHAR(255) NULL,
    category_id    INT UNSIGNED NULL,
    fa_record_id   INT UNSIGNED NULL,
    wp_record_id   INT UNSIGNED NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_pp_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    CONSTRAINT fk_pp_category FOREIGN KEY (category_id) REFERENCES `0_ksf_pro_personal_property_categories`(id) ON DELETE SET NULL,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
