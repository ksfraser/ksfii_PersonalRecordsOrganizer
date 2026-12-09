<?php

declare(strict_types=1);

namespace Ksfraser\PRO\Encryption;

use Ksfraser\CommonDb\Contract\DbConnectionInterface;
use Ksfraser\PRO\Exception\EncryptionException;
use Ksfraser\PRO\Exception\KeyNotFoundException;

/**
 * OpenSSL-backed key management.
 *
 * Pure-PHP crypto requiring no GPG extension:
 * - Symmetric data: AES-256-CBC (random IV per record)
 * * Key wrapping: RSA-OAEP (2048-bit) public/private key pairs
 *
 * User key pairs are persisted through the injected DbConnectionInterface in the
 * {@see Ksfraser\PRO\Encryption\UserKeyRepository}; this class performs only the
 * cryptographic transform so it can be unit-tested in isolation.
 *
 * Works identically under FrontAccounting (db_* via FaDbAdapter) and WordPress
 * (wpdb via WPDbAdapter), selected by DI.
 *
 * @since 1.0.0
 */
class OpenSSLKeyManagement implements KeyManagementInterface
{
    /** @var int */
    private $keyBits = 2048;

    /**
     * {@inheritdoc}
     */
    public function getPublicKey(string $recipientId): ?string
    {
        throw new EncryptionException(
            'OpenSSLKeyManagement::getPublicKey() is not a crypto transform; '
            . 'use UserKeyRepository to look up stored keys.'
        );
    }

    /**
     * {@inheritdoc}
     */
    public function getPrivateKey(string $userId): ?string
    {
        throw new EncryptionException(
            'OpenSSLKeyManagement::getPrivateKey() is not a crypto transform; '
            . 'use UserKeyRepository to look up stored keys.'
        );
    }

    /**
     * {@inheritdoc}
     */
    public function encryptKey(string $plainKey, string $publicKeyPem): string
    {
        $res = openssl_pkey_get_public($publicKeyPem);
        if ($res === false) {
            throw new EncryptionException('Invalid public key for key wrapping.');
        }
        $ok = openssl_public_encrypt($plainKey, $wrapped, $publicKeyPem, OPENSSL_PKCS1_OAEP_PADDING);
        openssl_free_key($res);
        if (!$ok) {
            throw new EncryptionException('Failed to wrap symmetric key with public key.');
        }
        return base64_encode($wrapped);
    }

    /**
     * {@inheritdoc}
     */
    public function decryptKey(string $wrappedKey, string $privateKeyPem): string
    {
        $res = openssl_pkey_get_private($privateKeyPem);
        if ($res === false) {
            throw new EncryptionException('Invalid private key for key unwrapping.');
        }
        $wrapped = base64_decode($wrappedKey);
        $ok = openssl_private_decrypt($wrapped, $unwrapped, $privateKeyPem, OPENSSL_PKCS1_OAEP_PADDING);
        openssl_free_key($res);
        if (!$ok) {
            throw new EncryptionException('Failed to unwrap symmetric key with private key.');
        }
        return $unwrapped;
    }

    /**
     * Generate a fresh RSA key pair (PEM).
     *
     * @return array{public: string, private: string}
     * @throws EncryptionException
     * @since 1.0.0
     */
    public function generateKeyPair(): array
    {
        $config = [
            'private_key_bits' => $this->keyBits,
            'private_key_type' => OPENSSL_KEYTYPE_RSA,
        ];
        $res = openssl_pkey_new($config);
        if ($res === false) {
            throw new EncryptionException('Failed to generate RSA key pair.');
        }
        $privDetail = null;
        $ok = openssl_pkey_export($res, $privDetail, null, $config);
        if (!$ok || !is_string($privDetail)) {
            throw new EncryptionException('Failed to export private key.');
        }
        $details = openssl_pkey_get_details($res);
        openssl_free_key($res);
        if (!is_array($details) || empty($details['key'])) {
            throw new EncryptionException('Failed to extract public key.');
        }
        return ['public' => $details['key'], 'private' => $privDetail];
    }

    /**
     * Encrypt data with a symmetric key (AES-256-CBC, random IV).
     *
     * @param string $plaintext
     * @param string $key raw 32-byte key
     * @return string base64(iv . ciphertext)
     * @throws EncryptionException
     * @since 1.0.0
     */
    public function encryptData(string $plaintext, string $key): string
    {
        $iv = random_bytes(16);
        $cipher = openssl_encrypt($plaintext, 'aes-256-cbc', $key, OPENSSL_RAW_DATA, $iv);
        if ($cipher === false) {
            throw new EncryptionException('AES-256-CBC encryption failed.');
        }
        return base64_encode($iv . $cipher);
    }

    /**
     * Decrypt data with a symmetric key.
     *
     * @param string $payload base64(iv . ciphertext)
     * @param string $key raw 32-byte key
     * @return string
     * @throws EncryptionException
     * @since 1.0.0
     */
    public function decryptData(string $payload, string $key): string
    {
        $raw = base64_decode($payload, true);
        if ($raw === false || strlen($raw) < 16) {
            throw new EncryptionException('Invalid encrypted payload.');
        }
        $iv = substr($raw, 0, 16);
        $cipher = substr($raw, 16);
        $plain = openssl_decrypt($cipher, 'aes-256-cbc', $key, OPENSSL_RAW_DATA, $iv);
        if ($plain === false) {
            throw new EncryptionException('AES-256-CBC decryption failed.');
        }
        return $plain;
    }

    /**
     * Generate a random 256-bit symmetric data key.
     *
     * @return string raw 32 bytes
     * @since 1.0.0
     */
    public function generateDataKey(): string
    {
        return random_bytes(32);
    }

    /**
     * {@inheritdoc}
     */
    public function storeUserKey(string $userId, string $publicKey, string $encryptedPrivateKey): void
    {
        throw new EncryptionException(
            'OpenSSLKeyManagement::storeUserKey() is not a crypto transform; '
            . 'use UserKeyRepository to persist keys.'
        );
    }

    /**
     * {@inheritdoc}
     */
    public function hasPublicKey(string $recipientId): bool
    {
        throw new EncryptionException(
            'OpenSSLKeyManagement::hasPublicKey() is not a crypto transform; '
            . 'use UserKeyRepository to check for stored keys.'
        );
    }
}
