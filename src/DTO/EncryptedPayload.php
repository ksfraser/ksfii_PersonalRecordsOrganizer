<?php

declare(strict_types=1);

namespace Ksfraser\PRO\DTO;

/**
 * Immutable result of a two-layer encryption operation.
 *
 * Holds the symmetrically-encrypted data plus the per-recipient wrapped data keys.
 *
 * @since 1.0.0
 */
class EncryptedPayload
{
    /** @var string base64(iv . ciphertext) */
    public $data;
    /** @var string[] recipient_id => wrapped key (base64) */
    public $wrappedKeys;
    /** @var string */
    public $entityType;
    /** @var string */
    public $entityId;
    /** @var string */
    public $fieldName;

    /**
     * @param string $data
     * @param string[] $wrappedKeys
     * @param string $entityType
     * @param string $entityId
     * @param string $fieldName
     * @since 1.0.0
     */
    public function __construct(
        string $data,
        array $wrappedKeys,
        string $entityType,
        string $entityId,
        string $fieldName
    ) {
        $this->data = $data;
        $this->wrappedKeys = $wrappedKeys;
        $this->entityType = $entityType;
        $this->entityId = $entityId;
        $this->fieldName = $fieldName;
    }

    /**
     * @return string[]
     */
    public function recipients(): array
    {
        return array_keys($this->wrappedKeys);
    }

    /**
     * @return bool
     */
    public function hasRecipient(string $recipientId): bool
    {
        return isset($this->wrappedKeys[$recipientId]);
    }
}
