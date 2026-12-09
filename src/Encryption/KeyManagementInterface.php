<?php

declare(strict_types=1);

namespace Ksfraser\PRO\Encryption;

use Ksfraser\PRO\Exception\KeyNotFoundException;

/**
 * Pluggable key-management contract.
 *
 * Platforms implement this to wrap/unwrap data keys per recipient:
 * - FA adapter: GPG-backed (delegates to ksf_FA_GPG hooks)
 * - WP adapter: OpenSSL/RSA-backed (keys stored per user)
 *
 * The Business Logic package never touches platform crypto directly; it
 * depends on this interface injected via DI.
 *
 * @since 1.0.0
 */
interface KeyManagementInterface
{
    /**
     * Return the public key (PEM) for a recipient, or null if none.
     *
     * @param string $recipientId user id, team id, or 'master'
     * @return string|null
     * @since 1.0.0
     */
    public function getPublicKey(string $recipientId): ?string;

    /**
     * Return the decrypted private key (PEM) for a user, or null if none.
     *
     * @param string $userId
     * @return string|null
     * @since 1.0.0
     */
    public function getPrivateKey(string $userId): ?string;

    /**
     * Wrap (encrypt) a symmetric data key with a recipient's public key.
     *
     * @param string $plainKey
     * @param string $publicKey PEM public key
     * @return string wrapped key
     * @throws KeyNotFoundException
     * @since 1.0.0
     */
    public function encryptKey(string $plainKey, string $publicKey): string;

    /**
     * Unwrap (decrypt) a wrapped symmetric data key with a user's private key.
     *
     * @param string $encryptedKey
     * @param string $privateKey PEM private key
     * @return string unwrapped key
     * @throws KeyNotFoundException
     * @since 1.0.0
     */
    public function decryptKey(string $encryptedKey, string $privateKey): string;

    /**
     * Store a user's key pair (public + encrypted private).
     *
     * @param string $userId
     * @param string $publicKey PEM public key
     * @param string $encryptedPrivateKey PEM private key, encrypted at rest
     * @since 1.0.0
     */
    public function storeUserKey(string $userId, string $publicKey, string $encryptedPrivateKey): void;

    /**
     * Check whether a recipient has a usable public key.
     *
     * @param string $recipientId
     * @return bool
     * @since 1.0.0
     */
    public function hasPublicKey(string $recipientId): bool;
}
