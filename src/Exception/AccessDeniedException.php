<?php

declare(strict_types=1);

namespace Ksfraser\PRO\Exception;

/**
 * Thrown when a user attempts to decrypt or share data they are not authorized for.
 *
 * @since 1.0.0
 */
class AccessDeniedException extends EncryptionException
{
}
