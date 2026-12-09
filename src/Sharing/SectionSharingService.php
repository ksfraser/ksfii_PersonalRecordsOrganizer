<?php

declare(strict_types=1);

namespace Ksfraser\PRO\Sharing;

use Ksfraser\CommonDb\Contract\DbConnectionInterface;
use Ksfraser\Encryption\Exception\EncryptionException;
use Ksfraser\PRO\DTO\EncryptedPayload;
use Ksfraser\PRO\DTO\SectionShare;
use Ksfraser\PRO\Encryption\DataEncryptionService;
use Ksfraser\PRO\Exception\AccessDeniedException;

/**
 * Section sharing business logic.
 *
 * Manages who can view/edit which sections of a client's record, recording
 * PIPEDA consent (given/revoked timestamps) and coordinating key grants with the
 * two-layer encryption service so a grantee can only decrypt sections they've been
 * explicitly given access to.
 *
 * Platform I/O (FA db_* vs WP $wpdb) and auth are injected via DI; this service
 * is identical under both portals.
 *
 * @since 1.0.0
 */
class SectionSharingService
{
    /** @var DbConnectionInterface */
    private $db;
    /** @var string */
    private $prefix;
    /** @var DataEncryptionService */
    private $encryption;

    /**
     * @param DbConnectionInterface $db
     * @param string $prefix platform table prefix
     * @param DataEncryptionService $encryption
     * @since 1.0.0
     */
    public function __construct(DbConnectionInterface $db, string $prefix, DataEncryptionService $encryption)
    {
        $this->db = $db;
        $this->prefix = $prefix;
        $this->encryption = $encryption;
    }

    /**
     * Share a section with a grantee. Wraps the section's data key for the grantee
     * so they can decrypt it.
     *
     * @param EncryptedPayload $payload the encrypted section payload
     * @param string $ownerUserId
     * @param string $granteeUserId
     * @param string $permission 'view'|'edit'
     * @param string $consentGivenAt ISO timestamp when owner granted consent
     * @return SectionShare
     * @throws EncryptionException
     * @since 1.0.0
     */
    public function grant(
        EncryptedPayload $payload,
        string $ownerUserId,
        string $granteeUserId,
        string $permission = 'view',
        string $consentGivenAt = null
    ): SectionShare {
        if ($consentGivenAt === null) {
            $consentGivenAt = date('Y-m-d H:i:s');
        }

        $share = new SectionShare(
            $payload->entityType,
            $payload->entityId,
            $ownerUserId,
            $granteeUserId,
            $permission,
            null
        );
        $share->consentGivenAt = $consentGivenAt;

        // Persist the share grant first.
        $this->db->executeUpdate(
            "INSERT INTO {$this->prefix}ksf_pro_section_shares
                (section_type, section_id, owner_user_id, grantee_user_id, permission,
                 consent_given_at, consent_revoked_at, created_at, updated_at)
             VALUES (?, ?, ?, ?, ?, ?, NULL, NOW(), NOW())
             ON DUPLICATE KEY UPDATE permission = VALUES(permission),
                                     consent_given_at = VALUES(consent_given_at),
                                     consent_revoked_at = NULL,
                                     updated_at = NOW()",
            [
                $share->sectionType, $share->sectionId, $share->ownerUserId,
                $share->granteeUserId, $share->permission, $share->consentGivenAt,
            ]
        );
        $share->id = (int) $this->db->lastInsertId();

        // Wrap the data key for the grantee so they can decrypt this section.
        $this->encryption->grantTo($payload, $granteeUserId);

        return $share;
    }

    /**
     * Revoke a grantee's access to a section (PIPEDA right to withdraw consent).
     * Removes their wrapped data key so they can no longer decrypt.
     *
     * @param string $sectionType
     * @param string $sectionId
     * @param string $ownerUserId
     * @param string $granteeUserId
     * @param string $consentRevokedAt ISO timestamp
     * @return bool true if a grant existed and was revoked
     * @since 1.0.0
     */
    public function revoke(
        string $sectionType,
        string $sectionId,
        string $ownerUserId,
        string $granteeUserId,
        string $consentRevokedAt = null
    ): bool {
        if ($consentRevokedAt === null) {
            $consentRevokedAt = date('Y-m-d H:i:s');
        }

        $share = $this->find($sectionType, $sectionId, $ownerUserId, $granteeUserId);
        if ($share === null || $share->isRevoked()) {
            return false;
        }

        $this->db->executeUpdate(
            "UPDATE {$this->prefix}ksf_pro_section_shares
             SET consent_revoked_at = ?, updated_at = NOW()
             WHERE section_type = ? AND section_id = ? AND owner_user_id = ?
               AND grantee_user_id = ? AND consent_revoked_at IS NULL",
            [$consentRevokedAt, $sectionType, $sectionId, $ownerUserId, $granteeUserId]
        );

        // Remove the grantee's wrapped data key for this section so decryption fails.
        $payload = new EncryptedPayload('', [], $sectionType, $sectionId, '');
        $this->encryption->revokeFrom($payload, $granteeUserId);

        return true;
    }

    /**
     * List active shares granted by an owner.
     *
     * @param string $sectionType
     * @param string $sectionId
     * @param string $ownerUserId
     * @return SectionShare[]
     * @since 1.0.0
     */
    public function listByOwner(string $sectionType, string $sectionId, string $ownerUserId): array
    {
        $rows = $this->db->fetchAll(
            "SELECT id, section_type, section_id, owner_user_id, grantee_user_id,
                    permission, consent_given_at, consent_revoked_at, created_at, updated_at
             FROM {$this->prefix}ksf_pro_section_shares
             WHERE section_type = ? AND section_id = ? AND owner_user_id = ?
             ORDER BY created_at DESC",
            [$sectionType, $sectionId, $ownerUserId]
        );
        return $this->hydrateShares($rows);
    }

    /**
     * List sections shared with a grantee (what they can view/edit).
     *
     * @param string $granteeUserId
     * @return SectionShare[]
     * @since 1.0.0
     */
    public function listForGrantee(string $granteeUserId): array
    {
        $rows = $this->db->fetchAll(
            "SELECT id, section_type, section_id, owner_user_id, grantee_user_id,
                    permission, consent_given_at, consent_revoked_at, created_at, updated_at
             FROM {$this->prefix}ksf_pro_section_shares
             WHERE grantee_user_id = ? AND consent_revoked_at IS NULL
             ORDER BY created_at DESC",
            [$granteeUserId]
        );
        return $this->hydrateShares($rows);
    }

    /**
     * Check whether a grantee has an active grant for a section.
     *
     * @param string $sectionType
     * @param string $sectionId
     * @param string $ownerUserId
     * @param string $granteeUserId
     * @return SectionShare|null
     * @since 1.0.0
     */
    public function find(
        string $sectionType,
        string $sectionId,
        string $ownerUserId,
        string $granteeUserId
    ): ?SectionShare {
        $row = $this->db->fetchAssoc(
            "SELECT id, section_type, section_id, owner_user_id, grantee_user_id,
                    permission, consent_given_at, consent_revoked_at, created_at, updated_at
             FROM {$this->prefix}ksf_pro_section_shares
             WHERE section_type = ? AND section_id = ? AND owner_user_id = ?
               AND grantee_user_id = ?
             LIMIT 1",
            [$sectionType, $sectionId, $ownerUserId, $granteeUserId]
        );
        return $row === null ? null : $this->hydrateShare($row);
    }

    /**
     * Return all grantees (user ids) with an active grant for a section, used by
     * the encryption layer to build the recipient list when (re)encrypting.
     *
     * @param string $sectionType
     * @param string $sectionId
     * @return string[]
     * @since 1.0.0
     */
    public function activeGrantees(string $sectionType, string $sectionId): array
    {
        $rows = $this->db->fetchAll(
            "SELECT grantee_user_id FROM {$this->prefix}ksf_pro_section_shares
             WHERE section_type = ? AND section_id = ? AND consent_revoked_at IS NULL",
            [$sectionType, $sectionId]
        );
        $out = [];
        foreach ($rows as $row) {
            $out[] = $row['grantee_user_id'];
        }
        return $out;
    }

    /** @return SectionShare[] */
    private function hydrateShares(array $rows): array
    {
        $out = [];
        foreach ($rows as $row) {
            $out[] = $this->hydrateShare($row);
        }
        return $out;
    }

    private function hydrateShare(array $row): SectionShare
    {
        $share = new SectionShare(
            $row['section_type'],
            $row['section_id'],
            $row['owner_user_id'],
            $row['grantee_user_id'],
            $row['permission'],
            (int) $row['id']
        );
        $share->consentGivenAt = $row['consent_given_at'] ?? null;
        $share->consentRevokedAt = $row['consent_revoked_at'] ?? null;
        $share->createdAt = $row['created_at'] ?? null;
        $share->updatedAt = $row['updated_at'] ?? null;
        return $share;
    }
}
