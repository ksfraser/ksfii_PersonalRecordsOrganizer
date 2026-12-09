CREATE TABLE IF NOT EXISTS `0_ksf_pro_data_keys` (
    id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    entity_type     VARCHAR(32)     NOT NULL,
    entity_id       VARCHAR(64)     NOT NULL,
    field_name      VARCHAR(64)     NOT NULL,
    recipient_id    VARCHAR(64)     NOT NULL,
    wrapped_key     TEXT            NOT NULL,
    created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY unique_entity_field_recipient (entity_type, entity_id, field_name, recipient_id),
    KEY idx_entity (entity_type, entity_id),
    KEY idx_recipient (recipient_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Audit log for all encrypt/decrypt/key grant/revoke operations (PIPEDA).
