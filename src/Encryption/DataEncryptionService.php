<?php

declare(strict_types=1);

namespace Ksfraser\PRO\Encryption;

use Ksfraser\CommonDb\Contract\DbConnectionInterface;
use Ksfraser\Encryption\Exception\KeyNotFoundException;
use Ksfraser\Encryption\KeyManagementInterface;
use Ksfraser\Encryption\OpenSSLKeyManagement;
use Ksfraser\PRO\DTO\EncryptedPayload;
use Ksfraser\PRO\Exception\AccessDeniedException;

/**
 * Two-layer encryption service (LUKS-style for database records).
 *
 * Layer 1: data is encrypted with a random symmetric (AES-256) data key per record/field.
 * Layer 2: that data key is wrapped (RSA-OAEP) with each authorized recipient's public key,
 *   including the app-owner master key so the owner can always decrypt in an emergency.
 *
 * If a user has no wrapped data key for a field, they cannot decrypt it regardless of
 * anything else — access is granted solely by adding their wrapped key.
 *
 * Dependencies (injected via DI):
 * - KeyManagementInterface: crypto transforms (platform swap: GPG vs OpenSSL)
 * - UserKeyRepository: stored per-user key pairs
 * - DbConnectionInterface: persists wrapped data keys
 *
 * @since 1.0.0
 */
class DataEncryptionService
{
    const RECIPIENT_MASTER = 'master';

    /** @var KeyManagementInterface */
    private $keyManagement;
    /** @var UserKeyRepository */
    private $userKeys;
    /** @var DbConnectionInterface */
    private $db;
    /** @var string */
    private $prefix;

    /**
     * @param KeyManagementInterface $keyManagement
     * @param UserKeyRepository $userKeys
     * @param DbConnectionInterface $db
     * @param string $prefix platform table prefix
     * @since 1.0.0
     */
    public function __construct(
        KeyManagementInterface $keyManagement,
        UserKeyRepository $userKeys,
        DbConnectionInterface $db,
        string $prefix = ''
    ) {
        $this->keyManagement = $keyManagement;
        $this->userKeys = $userKeys;
        $this->db = $db;
        $this->prefix = $prefix;
    }

    /**
     * Encrypt a value for a set of recipients plus the app-owner master.
     *
     * @param string $plaintext
     * @param string[] $recipientIds user/team ids to grant decryption to
     * @param string $entityType e.g. 'client', 'section'
     * @param string $entityId
     * @param string $fieldName
     * @return EncryptedPayload
     * @throws EncryptionException
     * @since 1.0.0
     */
    public function encryptFor(
        string $plaintext,
        array $recipientIds,
        string $entityType,
        string $entityId,
        string $fieldName
    ): EncryptedPayload {
        $recipientIds = array_unique(array_merge($recipientIds, [self::RECIPIENT_MASTER]));

        $dataKey = $this->keyManagement->generateDataKey();
        $encryptedData = $this->keyManagement->encryptData($plaintext, $dataKey);

        $wrappedKeys = [];
        foreach ($recipientIds as $recipientId) {
            $publicKey = $this->resolvePublicKey($recipientId);
            if ($publicKey === null) {
                throw new KeyNotFoundException("No public key for recipient '{$recipientId}'.");
            }
            $wrappedKeys[$recipientId] = $this->keyManagement->encryptKey($dataKey, $publicKey);
        }

        $this->storeWrappedKeys($entityType, $entityId, $fieldName, $wrappedKeys);
        $this->audit('encrypt', $entityType, $entityId, $fieldName);

        return new EncryptedPayload(
            $encryptedData,
            $wrappedKeys,
            $entityType,
            $entityId,
            $fieldName
        );
    }

    /**
     * Decrypt a value for a specific user.
     *
     * The caller (platform layer) is responsible for obtaining the user's raw
     * private key PEM — e.g. by decrypting the at-rest-encrypted private key stored
     * in {@see UserKeyRepository} with credentials from the current session — and
     * passing it here. The BL package never handles user passwords directly.
     *
     * @param EncryptedPayload $payload
     * @param string $userId
     * @param string $privateKey raw private key PEM (decrypted by the platform layer)
     * @return string
     * @throws AccessDeniedException if the user has no wrapped key
     * @throws EncryptionException
     * @since 1.0.0
     */
    public function decryptFor(EncryptedPayload $payload, string $userId, string $privateKey): string
    {
        if (!isset($payload->wrappedKeys[$userId])) {
            throw new AccessDeniedException(
                "User '{$userId}' has no wrapped data key for "
                . "{$payload->entityType}:{$payload->entityId}:{$payload->fieldName}"
            );
        }

        $dataKey = $this->keyManagement->decryptKey($payload->wrappedKeys[$userId], $privateKey);

        return $this->keyManagement->decryptData($payload->data, $dataKey);
    }

    /**
     * Re-wrap an existing data key for an additional recipient (grant access).
     *
     * The caller supplies the source user (whose wrapped key will be unwrapped)
     * and that user's raw private key PEM. The platform layer obtains the private
     * key from the current session credentials.
     *
     * @param EncryptedPayload $payload
     * @param string $recipientId user/team id to grant access to
     * @param string $sourceUserId id of an existing recipient whose key unwraps the data key
     * @param string $sourcePrivateKey raw private key PEM for $sourceUserId
     * @throws EncryptionException
     * @since 1.0.0
     */
    public function grantTo(EncryptedPayload $payload, string $recipientId, string $sourceUserId, string $sourcePrivateKey): void
    {
        $publicKey = $this->resolvePublicKey($recipientId);
        if ($publicKey === null) {
            throw new KeyNotFoundException("No public key for recipient '{$recipientId}'.");
        }

        if (!isset($payload->wrappedKeys[$sourceUserId])) {
            throw new EncryptionException("Source user '{$sourceUserId}' has no wrapped data key to unwrap.");
        }
        $dataKey = $this->keyManagement->decryptKey($payload->wrappedKeys[$sourceUserId], $sourcePrivateKey);

        $payload->wrappedKeys[$recipientId] = $this->keyManagement->encryptKey($dataKey, $publicKey);
        $this->storeWrappedKeys(
            $payload->entityType,
            $payload->entityId,
            $payload->fieldName,
            [$recipientId => $payload->wrappedKeys[$recipientId]]
        );
        $this->audit('key_created', $payload->entityType, $payload->entityId, $payload->fieldName);
    }

    /**
     * Revoke a recipient's access by removing their wrapped key.
     *
     * @param EncryptedPayload $payload
     * @param string $recipientId
     * @since 1.0.0
     */
    public function revokeFrom(EncryptedPayload $payload, string $recipientId): void
    {
        if ($recipientId === self::RECIPIENT_MASTER) {
            throw new EncryptionException('Cannot revoke master (app-owner) access.');
        }
        unset($payload->wrappedKeys[$recipientId]);
        $this->db->executeUpdate(
            "DELETE FROM {$this->prefix}ksf_pro_data_keys
             WHERE entity_type = ? AND entity_id = ? AND field_name = ? AND recipient_id = ?",
            [$payload->entityType, $payload->entityId, $payload->fieldName, $recipientId]
        );
        $this->audit('key_revoked', $payload->entityType, $payload->entityId, $payload->fieldName);
    }

    /**
     * Resolve a public key for a recipient. The 'master' recipient maps to the
     * app-owner master key row.
     *
     * @param string $recipientId
     * @return string|null
     * @since 1.0.0
     */
    private function resolvePublicKey(string $recipientId): ?string
    {
        if ($recipientId === self::RECIPIENT_MASTER) {
            return $this->loadMasterPublicKey();
        }
        return $this->userKeys->getPublicKey($recipientId);
    }

    /**
     * Load the app-owner master public key from the master key table.
     *
     * @return string|null
     * @since 1.0.0
     */
    private function loadMasterPublicKey(): ?string
    {
        $row = $this->db->fetchAssoc(
            "SELECT public_key FROM {$this->prefix}ksf_pro_master_key WHERE inactive = 0 LIMIT 1",
            []
        );
        return $row === null ? null : $row['public_key'];
    }

    /**
     * Persist wrapped keys, replacing existing rows for the same entity/field.
     *
     * @param string $entityType
     * @param string $entityId
     * @param string $fieldName
     * @param string[] $wrappedKeys recipient_id => wrapped key
     * @since 1.0.0
     */
    private function storeWrappedKeys(string $entityType, string $entityId, string $fieldName, array $wrappedKeys): void
    {
        $this->db->executeUpdate(
            "DELETE FROM {$this->prefix}ksf_pro_data_keys
             WHERE entity_type = ? AND entity_id = ? AND field_name = ?",
            [$entityType, $entityId, $fieldName]
        );
        foreach ($wrappedKeys as $recipientId => $wrappedKey) {
            $this->db->executeUpdate(
                "INSERT INTO {$this->prefix}ksf_pro_data_keys
                    (entity_type, entity_id, field_name, recipient_id, wrapped_key, created_at, updated_at)
                 VALUES (?, ?, ?, ?, ?, NOW(), NOW())
                 ON DUPLICATE KEY UPDATE wrapped_key = VALUES(wrapped_key), updated_at = NOW()",
                [$entityType, $entityId, $fieldName, $recipientId, $wrappedKey]
            );
        }
    }

    /**
     * @param string $action
     * @param string $entityType
     * @param string $entityId
     * @param string $fieldName
     * @since 1.0.0
     */
    private function audit(string $action, string $entityType, string $entityId, string $fieldName): void
    {
        $this->db->executeUpdate(
            "INSERT INTO {$this->prefix}ksf_pro_encryption_audit
                (action, actor_id, entity_type, entity_id, field_name, created_at)
             VALUES (?, ?, ?, ?, ?, NOW())",
            [$action, 'system', $entityType, $entityId, $fieldName]
        );
    }
}
