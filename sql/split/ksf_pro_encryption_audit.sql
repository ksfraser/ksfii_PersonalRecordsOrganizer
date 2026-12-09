CREATE TABLE IF NOT EXISTS `0_ksf_pro_encryption_audit` (
    id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    action          VARCHAR(32)     NOT NULL,
    actor_id        VARCHAR(64)     NOT NULL,
    entity_type     VARCHAR(32)     NULL,
    entity_id       VARCHAR(64)     NULL,
    field_name      VARCHAR(64)     NULL,
    ip_address      VARCHAR(45)     NULL,
    user_agent      VARCHAR(255)    NULL,
    created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,

    KEY idx_actor (actor_id, created_at),
    KEY idx_entity (entity_type, entity_id, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Section sharing grants (owner -> grantee, with PIPEDA consent timestamps).
