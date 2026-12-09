<?php

declare(strict_types=1);

namespace Ksfraser\PRO\Encryption;

use ksfraser\CommonDb\Contract\DbConnectionInterface;
use Ksfraser\Encryption\Exception\KeyNotFoundException;

/**
 * Persists and retrieves per-user encryption key pairs.
 *
 * Table: ksf_pro_user_keys (platform prefix applied by the DbConnection adapter).
 *
 * @since 1.0.0
 */
class UserKeyRepository
{
    /** @var DbConnectionInterface */
    private $db;
    /** @var string */
    private $prefix;

    /**
     * @param DbConnectionInterface $db
     * @param string $prefix platform table prefix applied by the adapter ('' for FA, wpdb->prefix for WP)
     * @since 1.0.0
     */
    public function __construct(DbConnectionInterface $db, string $prefix = '')
    {
        $this->db = $db;
        $this->prefix = $prefix;
    }

    /**
     * @param string $userId
     * @return string|null public key PEM, or null
     * @since 1.0.0
     */
    public function getPublicKey(string $userId): ?string
    {
        $row = $this->db->fetchAssoc(
            "SELECT public_key FROM {$this->prefix}ksf_pro_user_keys WHERE user_id = ? AND inactive = 0 LIMIT 1",
            [$userId]
        );
        return $row === null ? null : $row['public_key'];
    }

    /**
     * @param string $userId
     * @return string|null encrypted private key PEM, or null
     * @since 1.0.0
     */
    public function getEncryptedPrivateKey(string $userId): ?string
    {
        $row = $this->db->fetchAssoc(
            "SELECT encrypted_private_key FROM {$this->prefix}ksf_pro_user_keys WHERE user_id = ? AND inactive = 0 LIMIT 1",
            [$userId]
        );
        return $row === null ? null : $row['encrypted_private_key'];
    }

    /**
     * @param string $userId
     * @param string $publicKey PEM
     * @param string $encryptedPrivateKey PEM (encrypted at rest)
     * @since 1.0.0
     */
    public function storeUserKey(string $userId, string $publicKey, string $encryptedPrivateKey): void
    {
        $this->db->executeUpdate(
            "INSERT INTO {$this->prefix}ksf_pro_user_keys
                (user_id, public_key, encrypted_private_key, inactive, created_at, updated_at)
             VALUES (?, ?, ?, 0, NOW(), NOW())
             ON DUPLICATE KEY UPDATE public_key = VALUES(public_key),
                                     encrypted_private_key = VALUES(encrypted_private_key),
                                     updated_at = NOW()",
            [$userId, $publicKey, $encryptedPrivateKey]
        );
    }

    /**
     * @param string $userId
     * @return bool
     * @since 1.0.0
     */
    public function hasPublicKey(string $userId): bool
    {
        return $this->db->fetchAssoc(
            "SELECT 1 FROM {$this->prefix}ksf_pro_user_keys WHERE user_id = ? AND inactive = 0 LIMIT 1",
            [$userId]
        ) !== null;
    }

    /**
     * Mark a user's keys inactive (revocation).
     *
     * @param string $userId
     * @since 1.0.0
     */
    public function revokeUserKey(string $userId): void
    {
        $this->db->executeUpdate(
            "UPDATE {$this->prefix}ksf_pro_user_keys SET inactive = 1, updated_at = NOW() WHERE user_id = ?",
            [$userId]
        );
    }
}
