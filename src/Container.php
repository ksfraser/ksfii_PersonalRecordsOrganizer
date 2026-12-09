<?php

declare(strict_types=1);

namespace Ksfraser\PRO;

use Ksfraser\CommonDb\Contract\DbConnectionInterface;
use Ksfraser\PRO\Encryption\DataEncryptionService;
use Ksfraser\PRO\Encryption\KeyManagementInterface;
use Ksfraser\PRO\Encryption\MasterKeyService;
use Ksfraser\PRO\Encryption\OpenSSLKeyManagement;
use Ksfraser\PRO\Encryption\UserKeyRepository;
use Ksfraser\PRO\Sharing\SectionSharingService;

/**
 * Dependency-injection container for the PRO Business Logic package.
 *
 * Platforms (FA advisor portal / WP customer portal) instantiate this with their
 * own DbConnectionInterface implementation (FaDbAdapter or WPDbAdapter) and a
 * KeyManagementInterface (GPG-backed or pure OpenSSL). All business-logic
 * services are then identical across portals; only the injected adapters differ.
 *
 * @since 1.0.0
 */
class Container
{
    /** @var DbConnectionInterface */
    private $db;
    /** @var string */
    private $prefix;
    /** @var KeyManagementInterface|null */
    private $keyManagement = null;
    /** @var DataEncryptionService|null */
    private $encryption = null;
    /** @var MasterKeyService|null */
    private $masterKey = null;
    /** @var SectionSharingService|null */
    private $sharing = null;

    /**
     * @param DbConnectionInterface $db platform DB adapter
     * @param string $prefix table prefix applied by the adapter ('' for FA, 'wp_' for WP)
     * @since 1.0.0
     */
    public function __construct(DbConnectionInterface $db, string $prefix = '')
    {
        $this->db = $db;
        $this->prefix = $prefix;
    }

    /**
     * @param KeyManagementInterface $keyManagement
     * @return $this
     * @since 1.0.0
     */
    public function setKeyManagement(KeyManagementInterface $keyManagement): self
    {
        $this->keyManagement = $keyManagement;
        return $this;
    }

    public function keyManagement(): KeyManagementInterface
    {
        if ($this->keyManagement === null) {
            $this->keyManagement = new OpenSSLKeyManagement();
        }
        return $this->keyManagement;
    }

    public function userKeys(): UserKeyRepository
    {
        return new UserKeyRepository($this->db, $this->prefix);
    }

    public function masterKey(): MasterKeyService
    {
        if ($this->masterKey === null) {
            $this->masterKey = new MasterKeyService($this->db, $this->prefix, $this->keyManagement());
        }
        return $this->masterKey;
    }

    public function encryption(): DataEncryptionService
    {
        if ($this->encryption === null) {
            $this->encryption = new DataEncryptionService(
                $this->keyManagement(),
                $this->userKeys(),
                $this->db,
                $this->prefix
            );
        }
        return $this->encryption;
    }

    public function sharing(): SectionSharingService
    {
        if ($this->sharing === null) {
            $this->sharing = new SectionSharingService($this->db, $this->prefix, $this->encryption());
        }
        return $this->sharing;
    }
}
