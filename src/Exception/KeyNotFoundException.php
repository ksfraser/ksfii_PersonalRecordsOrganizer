<?php

declare(strict_types=1);

namespace Ksfraser\PRO\Exception;

/**
 * Thrown when no usable key exists for a recipient (user, team, or master).
 *
 * @since 1.0.0
 */
class KeyNotFoundException extends EncryptionException
{
}
