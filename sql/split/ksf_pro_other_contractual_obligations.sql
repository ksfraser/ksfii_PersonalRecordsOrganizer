CREATE TABLE IF NOT EXISTS `0_ksf_pro_other_contractual_obligations` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    client_id      INT UNSIGNED    NOT NULL,
    description    TEXT            NULL,
    document_location VARCHAR(255) NULL,
    notes          TEXT            NULL,
    created_at     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_oco_client FOREIGN KEY (client_id) REFERENCES `0_ksf_pro_clients`(id) ON DELETE CASCADE,
    KEY idx_client (client_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------------
-- Section tables (one per xlsx tab). Each has client_id -> clients.id plus
-- section-specific person/organization FKs. fa_record_id / wp_record_id enable
-- cross-platform matching between the FA advisor portal and WP customer portal.
-- ---------------------------------------------------------------------------
