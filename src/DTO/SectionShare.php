<?php

declare(strict_types=1);

namespace Ksfraser\PRO\DTO;

/**
 * A share grant: owner -> grantee on a section, with permission level.
 *
 * @since 1.0.0
 */
class SectionShare
{
    public ?int $id = null;
    public string $sectionType;
    public string $sectionId;
    public string $ownerUserId;
    public string $granteeUserId;
    /** @var string 'view'|'edit' */
    public string $permission = 'view';
    public ?string $consentGivenAt = null;
    public ?string $consentRevokedAt = null;
    public ?string $createdAt = null;
    public ?string $updatedAt = null;

    public function __construct(
        string $sectionType,
        string $sectionId,
        string $ownerUserId,
        string $granteeUserId,
        string $permission = 'view',
        ?int $id = null
    ) {
        $this->sectionType = $sectionType;
        $this->sectionId = $sectionId;
        $this->ownerUserId = $ownerUserId;
        $this->granteeUserId = $granteeUserId;
        $this->permission = $permission;
        $this->id = $id;
    }

    public function isRevoked(): bool
    {
        return $this->consentRevokedAt !== null;
    }

    public function isActive(): bool
    {
        return $this->consentGivenAt !== null && $this->consentRevokedAt === null;
    }
}
