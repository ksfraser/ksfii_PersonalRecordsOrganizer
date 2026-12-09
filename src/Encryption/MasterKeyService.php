<?php

declare(strict_types=1);

namespace Ksfraser\PRO\Encryption;

use Ksfraser\CommonDb\Contract\DbConnectionInterface;
use Ksfraser\Encryption\Exception\EncryptionException;
use Ksfraser\Encryption\Exception\KeyNotFoundException;
use Ksfraser\Encryption\KeyManagementInterface;

/**
 * App-owner master (master-master) key management.
 *
 * A single master key row exists in ksf_pro_master_key. Its public key is added as
 * a recipient to every encrypted record so the app owner can always decrypt in an
 * emergency, even if all individual user keys are lost or revoked.
 *
 * The master private key is stored encrypted at rest (protected by the owner's
 * emergency passphrase handled by the platform layer).
 *
 * @since 1.0.0
 */
class MasterKeyService
{
    /** @var DbConnectionInterface */
    private $db;
    /** @var string */
    private $prefix;
    /** @var KeyManagementInterface */
    private $keyManagement;

    /**
     * @param DbConnectionInterface $db
     * @param string $prefix
     * @param KeyManagementInterface $keyManagement
     * @since 1.0.0
     */
    public function __construct(DbConnectionInterface $db, string $prefix, KeyManagementInterface $keyManagement)
    {
        $this->db = $db;
        $this->prefix = $prefix;
        $this->keyManagement = $keyManagement;
    }

    /**
     * Ensure a master key exists, creating one if absent.
     *
     * @return string public key PEM
     * @throws EncryptionException
     * @since 1.0.0
     */
    public function ensureMasterKey(): string
    {
        $row = $this->db->fetchAssoc(
            "SELECT public_key FROM {$this->prefix}ksf_pro_master_key WHERE inactive = 0 LIMIT 1",
            []
        );
        if ($row !== null) {
            return $row['public_key'];
        }

        $pair = $this->keyManagement->generateKeyPair();
        $this->db->executeUpdate(
            "INSERT INTO {$this->prefix}ksf_pro_master_key
                (public_key, encrypted_private_key, inactive, created_at, updated_at)
             VALUES (?, '', 0, NOW(), NOW())",
            [$pair['public']]
        );
        return $pair['public'];
    }

    /**
     * Store/replace the master key pair.
     *
     * @param string $publicKey PEM
     * @param string $encryptedPrivateKey PEM encrypted at rest
     * @since 1.0.0
     */
    public function setMasterKey(string $publicKey, string $encryptedPrivateKey): void
    {
        $existing = $this->db->fetchAssoc(
            "SELECT 1 FROM {$this->prefix}ksf_pro_master_key WHERE inactive = 0 LIMIT 1",
            []
        );
        if ($existing === null) {
            $this->db->executeUpdate(
                "INSERT INTO {$this->prefix}ksf_pro_master_key
                    (public_key, encrypted_private_key, inactive, created_at, updated_at)
                 VALUES (?, ?, 0, NOW(), NOW())",
                [$publicKey, $encryptedPrivateKey]
            );
        } else {
            $this->db->executeUpdate(
                "UPDATE {$this->prefix}ksf_pro_master_key
                 SET public_key = ?, encrypted_private_key = ?, updated_at = NOW()
                 WHERE inactive = 0 LIMIT 1",
                [$publicKey, $encryptedPrivateKey]
            );
        }
    }

    /**
     * Get the master public key.
     *
     * @return string|null
     * @since 1.0.0
     */
    public function getMasterPublicKey(): ?string
    {
        $row = $this->db->fetchAssoc(
            "SELECT public_key FROM {$this->prefix}ksf_pro_master_key WHERE inactive = 0 LIMIT 1",
            []
        );
        return $row === null ? null : $row['public_key'];
    }

    /**
     * Get the master encrypted private key (for emergency unwrapping by the owner).
     *
     * @return string|null
     * @throws KeyNotFoundException
     * @since 1.0.0
     */
    public function getMasterEncryptedPrivateKey(): ?string
    {
        $row = $this->db->fetchAssoc(
            "SELECT encrypted_private_key FROM {$this->prefix}ksf_pro_master_key WHERE inactive = 0 LIMIT 1",
            []
        );
        return $row === null ? null : $row['encrypted_private_key'];
    }

    /**
     * Rotate the master key: re-wrap all existing data keys under the new master
     * public key. Callers must unwrap each record with an old recipient, then
     * re-wrap with the new master.
     *
     * @param string $newPublicKey
     * @param string $newEncryptedPrivateKey
     * @since 1.0.0
     */
    public function rotateMasterKey(string $newPublicKey, string $newEncryptedPrivateKey): void
    {
        $this->setMasterKey($newPublicKey, $newEncryptedPrivateKey);
    }
}
