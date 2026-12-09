CREATE TABLE IF NOT EXISTS `0_ksf_pro_person_xref` (
    id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    person_id      INT UNSIGNED    NOT NULL,
    record_type    VARCHAR(32)     NOT NULL COMMENT 'e.g. key_contact, beneficiary, advisor',
    record_id      INT UNSIGNED    NOT NULL COMMENT 'id in the section table',
    created_at     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_xref_person FOREIGN KEY (person_id) REFERENCES `0_ksf_pro_persons`(id) ON DELETE CASCADE,
    UNIQUE KEY unique_xref (person_id, record_type, record_id),
    KEY idx_record (record_type, record_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Free-text "Other Contractual Obligations" section
