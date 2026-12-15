<?php
/**
 * Pure-PHP Firebase Cloud Messaging (FCM HTTP v1 API) Helper
 * Zero external dependencies — works on cPanel shared hosting (PHP 8+ with openssl & curl).
 *
 * Configuration priority:
 *  1. File: php_api/firebase_service_account.json (or FIREBASE_SERVICE_ACCOUNT_PATH in config.php)
 *  2. Constant: FIREBASE_SERVICE_ACCOUNT_JSON in config.php
 *  3. Database: master_settings.firebase_service_account_json (configured via Admin Panel -> Master Settings)
 */

function base64UrlEncodeFcmPhp(string $data): string {
    return rtrim(strtr(base64_encode($data), '+/', '-_'), '=');
}

function parseFirebaseServiceAccountPhp($raw): ?array {
    if (is_array($raw)) {
        $sa = $raw;
    } else {
        $str = trim((string)$raw);
        if ($str === '') return null;
        $sa = json_decode($str, true);
    }
    if (!is_array($sa)) return null;
    $projectId = trim((string)($sa['project_id'] ?? ''));
    $clientEmail = trim((string)($sa['client_email'] ?? ''));
    $privateKey = trim((string)($sa['private_key'] ?? ''));
    if ($projectId === '' || $clientEmail === '' || $privateKey === '') {
        return null;
    }
    return [
        'project_id' => $projectId,
        'client_email' => $clientEmail,
        'private_key' => str_replace('\n', "\n", $privateKey),
        'token_uri' => trim((string)($sa['token_uri'] ?? 'https://oauth2.googleapis.com/token')) ?: 'https://oauth2.googleapis.com/token',
    ];
}

function loadFirebaseConfigPhp(PDO $pdo, bool $bypassCache = false): array {
    static $cached = null;
    if ($cached !== null && !$bypassCache) {
        return $cached;
    }

    $enabled = true;
    $dbJson = '';
    try {
        ensureAppSchemaPhp($pdo);
        $row = $pdo->query('SELECT firebase_service_account_json, fcm_enabled FROM master_settings WHERE id = 1 LIMIT 1')->fetch();
        if ($row) {
            $enabled = !isset($row['fcm_enabled']) || (int)$row['fcm_enabled'] === 1;
            $dbJson = trim((string)($row['firebase_service_account_json'] ?? ''));
        }
    } catch (Throwable $e) {
        // Ignore if table not ready yet
    }

    // 1. Check service account file
    $defaultPath = dirname(__DIR__) . DIRECTORY_SEPARATOR . 'firebase_service_account.json';
    $cfgPath = (defined('FIREBASE_SERVICE_ACCOUNT_PATH') && trim((string)FIREBASE_SERVICE_ACCOUNT_PATH) !== '')
        ? trim((string)FIREBASE_SERVICE_ACCOUNT_PATH)
        : $defaultPath;
    if (is_file($cfgPath) && is_readable($cfgPath)) {
        $sa = parseFirebaseServiceAccountPhp(@file_get_contents($cfgPath));
        if ($sa !== null) {
            $cached = ['configured' => true, 'enabled' => $enabled, 'source' => 'file', 'service_account' => $sa];
            return $cached;
        }
    }

    // 2. Check config.php inline JSON constant
    if (defined('FIREBASE_SERVICE_ACCOUNT_JSON') && trim((string)FIREBASE_SERVICE_ACCOUNT_JSON) !== '') {
        $sa = parseFirebaseServiceAccountPhp((string)FIREBASE_SERVICE_ACCOUNT_JSON);
        if ($sa !== null) {
            $cached = ['configured' => true, 'enabled' => $enabled, 'source' => 'config', 'service_account' => $sa];
            return $cached;
        }
    }

    // 3. Check database master_settings JSON
    if ($dbJson !== '') {
        $sa = parseFirebaseServiceAccountPhp($dbJson);
        if ($sa !== null) {
            $cached = ['configured' => true, 'enabled' => $enabled, 'source' => 'database', 'service_account' => $sa];
            return $cached;
        }
    }

    $cached = ['configured' => false, 'enabled' => $enabled, 'source' => 'none', 'service_account' => null];
    return $cached;
}

function getFcmDeviceStatsPhp(PDO $pdo): array {
    try {
        ensureAppSchemaPhp($pdo);
        $staffDevices = (int)$pdo->query("SELECT COUNT(*) FROM fcm_device_tokens WHERE recipient_type = 'staff' AND is_active = 1")->fetchColumn();
        $customerDevices = (int)$pdo->query("SELECT COUNT(*) FROM fcm_device_tokens WHERE recipient_type = 'customer' AND is_active = 1")->fetchColumn();
        return [
            'staff_devices' => $staffDevices,
            'customer_devices' => $customerDevices,
            'total_devices' => $staffDevices + $customerDevices,
        ];
    } catch (Throwable $e) {
        return ['staff_devices' => 0, 'customer_devices' => 0, 'total_devices' => 0];
    }
}

function registerFcmTokenPhp(
    PDO $pdo,
    string $recipientType,
    int $entityId,
    string $token,
    string $platform = 'android',
    string $appId = 'staff_app',
    ?string $role = null,
    ?string $deviceName = null
): bool {
    $cleanToken = trim($token);
    if ($cleanToken === '' || strlen($cleanToken) < 20 || $entityId <= 0) {
        return false;
    }
    ensureAppSchemaPhp($pdo);

    $userId = $recipientType === 'staff' ? $entityId : null;
    $customerId = $recipientType === 'customer' ? $entityId : null;
    $cleanPlatform = substr(strtolower(trim($platform)) ?: 'android', 0, 30);
    $cleanApp = substr(trim($appId) ?: ($recipientType === 'customer' ? 'customer_app' : 'staff_app'), 0, 60);
    $cleanRole = $role !== null ? substr(trim($role), 0, 30) : null;
    $cleanDev = $deviceName !== null && trim($deviceName) !== '' ? substr(trim($deviceName), 0, 120) : null;

    $stmt = $pdo->prepare(
        'INSERT INTO fcm_device_tokens (recipient_type, user_id, customer_id, role, app_id, platform, device_name, fcm_token, is_active, last_seen_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1, NOW())
         ON DUPLICATE KEY UPDATE
           recipient_type = VALUES(recipient_type),
           user_id = VALUES(user_id),
           customer_id = VALUES(customer_id),
           role = VALUES(role),
           app_id = VALUES(app_id),
           platform = VALUES(platform),
           device_name = COALESCE(VALUES(device_name), device_name),
           is_active = 1,
           last_seen_at = NOW()'
    );
    return $stmt->execute([$recipientType, $userId, $customerId, $cleanRole, $cleanApp, $cleanPlatform, $cleanDev, $cleanToken]);
}

function unregisterFcmTokenPhp(PDO $pdo, string $token): void {
    $cleanToken = trim($token);
    if ($cleanToken === '') return;
    try {
        ensureAppSchemaPhp($pdo);
        $pdo->prepare('UPDATE fcm_device_tokens SET is_active = 0 WHERE fcm_token = ?')->execute([$cleanToken]);
    } catch (Throwable $e) {
        // Ignore
    }
}

function getFirebaseAccessTokenPhp(array $sa, ?string &$errorOut = null): ?string {
    if (!function_exists('openssl_sign') || !function_exists('curl_init')) {
        $errorOut = 'PHP openssl or curl extension is not enabled on server.';
        return null;
    }

    $cacheKey = md5($sa['project_id'] . '|' . $sa['client_email']);
    $cacheFile = rtrim(sys_get_temp_dir(), '/\\') . DIRECTORY_SEPARATOR . 'woodcraft_fcm_token_' . $cacheKey . '.json';
    if (is_file($cacheFile)) {
        $raw = @file_get_contents($cacheFile);
        $cached = $raw ? json_decode($raw, true) : null;
        if (is_array($cached) && !empty($cached['access_token']) && ((int)($cached['expires_at'] ?? 0) > time() + 90)) {
            return (string)$cached['access_token'];
        }
    }

    $now = time();
    $header = base64UrlEncodeFcmPhp(json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
    $claims = base64UrlEncodeFcmPhp(json_encode([
        'iss' => $sa['client_email'],
        'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
        'aud' => $sa['token_uri'],
        'iat' => $now,
        'exp' => $now + 3600,
    ]));

    $signingInput = $header . '.' . $claims;
    $signature = '';
    $privKey = @openssl_pkey_get_private($sa['private_key']);
    if ($privKey === false) {
        $errorOut = 'Invalid Firebase service account private key.';
        return null;
    }
    $ok = @openssl_sign($signingInput, $signature, $privKey, OPENSSL_ALGO_SHA256);
    if (!$ok) {
        $errorOut = 'Failed to sign Firebase OAuth2 JWT.';
        return null;
    }

    $jwt = $signingInput . '.' . base64UrlEncodeFcmPhp($signature);

    $ch = curl_init($sa['token_uri']);
    curl_setopt_array($ch, [
        CURLOPT_POST => true,
        CURLOPT_POSTFIELDS => http_build_query([
            'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
            'assertion' => $jwt,
        ]),
        CURLOPT_HTTPHEADER => ['Content-Type: application/x-www-form-urlencoded'],
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_CONNECTTIMEOUT => 5,
        CURLOPT_TIMEOUT => 10,
    ]);
    $resp = curl_exec($ch);
    $curlErr = curl_error($ch);
    $httpCode = (int)curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);

    if ($httpCode !== 200 || !$resp) {
        $decodedErr = $resp ? json_decode((string)$resp, true) : null;
        $desc = is_array($decodedErr) ? (string)($decodedErr['error_description'] ?? $decodedErr['error'] ?? '') : '';
        $errorOut = "Firebase OAuth2 token failed (HTTP $httpCode): " . ($desc !== '' ? $desc : $curlErr);
        return null;
    }

    $data = json_decode((string)$resp, true);
    $accessToken = trim((string)($data['access_token'] ?? ''));
    if ($accessToken === '') {
        $errorOut = 'Firebase OAuth2 response missing access_token.';
        return null;
    }

    $expiresIn = max(300, (int)($data['expires_in'] ?? 3600));
    @file_put_contents($cacheFile, json_encode([
        'access_token' => $accessToken,
        'expires_at' => time() + $expiresIn,
    ]));

    return $accessToken;
}

function sendFcmToTokensPhp(
    PDO $pdo,
    array $tokens,
    string $title,
    string $body,
    array $data = [],
    bool $isUrgent = false
): array {
    $cleanTokens = array_values(array_unique(array_filter(array_map('trim', $tokens), fn($t) => $t !== '')));
    if (empty($cleanTokens)) {
        return ['status' => 'no_tokens', 'sent' => 0, 'failed' => 0, 'error' => null];
    }

    $cfg = loadFirebaseConfigPhp($pdo);
    if (empty($cfg['enabled'])) {
        return ['status' => 'disabled', 'sent' => 0, 'failed' => 0, 'error' => 'Firebase push notifications disabled in Master Settings.'];
    }
    if (empty($cfg['configured']) || empty($cfg['service_account'])) {
        return ['status' => 'not_configured', 'sent' => 0, 'failed' => 0, 'error' => 'Firebase service account is not configured yet.'];
    }

    $sa = $cfg['service_account'];
    $authErr = null;
    $accessToken = getFirebaseAccessTokenPhp($sa, $authErr);
    if ($accessToken === null) {
        return ['status' => 'auth_failed', 'sent' => 0, 'failed' => count($cleanTokens), 'error' => $authErr];
    }

    // FCM HTTP v1 requires all data map values to be strings
    $stringData = ['click_action' => 'FLUTTER_NOTIFICATION_CLICK'];
    foreach ($data as $k => $v) {
        if ($v === null) continue;
        $stringData[(string)$k] = is_bool($v) ? ($v ? '1' : '0') : (string)$v;
    }

    $channelId = $isUrgent ? 'woodcraft_red_alerts' : 'woodcraft_updates';
    $endpoint = 'https://fcm.googleapis.com/v1/projects/' . rawurlencode($sa['project_id']) . '/messages:send';

    $sent = 0;
    $failed = 0;
    $lastError = null;
    $deadTokens = [];

    foreach ($cleanTokens as $fcmToken) {
        $payload = json_encode([
            'message' => [
                'token' => $fcmToken,
                'notification' => [
                    'title' => mb_substr($title, 0, 180),
                    'body' => mb_substr($body, 0, 600),
                ],
                'data' => $stringData,
                'android' => [
                    'priority' => 'HIGH',
                    'notification' => [
                        'channel_id' => $channelId,
                        'sound' => 'default',
                        'default_sound' => true,
                        'notification_priority' => $isUrgent ? 'PRIORITY_MAX' : 'PRIORITY_HIGH',
                        'color' => $isUrgent ? '#D13B34' : '#2563EB',
                    ],
                ],
                'apns' => [
                    'headers' => [
                        'apns-priority' => '10',
                    ],
                    'payload' => [
                        'aps' => [
                            'sound' => 'default',
                            'badge' => 1,
                        ],
                    ],
                ],
            ],
        ], JSON_UNESCAPED_UNICODE);

        $ch = curl_init($endpoint);
        curl_setopt_array($ch, [
            CURLOPT_POST => true,
            CURLOPT_POSTFIELDS => $payload,
            CURLOPT_HTTPHEADER => [
                'Authorization: Bearer ' . $accessToken,
                'Content-Type: application/json',
            ],
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_CONNECTTIMEOUT => 4,
            CURLOPT_TIMEOUT => 8,
        ]);
        $resp = curl_exec($ch);
        $curlErr = curl_error($ch);
        $httpCode = (int)curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);

        if ($httpCode >= 200 && $httpCode < 300) {
            $sent++;
            continue;
        }

        $failed++;
        $errJson = $resp ? json_decode((string)$resp, true) : null;
        $errMsg = is_array($errJson) ? (string)($errJson['error']['message'] ?? '') : '';
        $errStatus = is_array($errJson) ? (string)($errJson['error']['status'] ?? '') : '';
        $errorCode = '';
        if (is_array($errJson['error']['details'] ?? null)) {
            foreach ($errJson['error']['details'] as $detail) {
                if (!empty($detail['errorCode'])) {
                    $errorCode = (string)$detail['errorCode'];
                }
            }
        }
        $lastError = "HTTP $httpCode $errStatus $errorCode $errMsg $curlErr";

        // Auto-deactivate unregistered / invalid device tokens
        if ($httpCode === 404 || in_array($errorCode, ['UNREGISTERED', 'INVALID_ARGUMENT', 'SENDER_ID_MISMATCH'], true)) {
            $deadTokens[] = $fcmToken;
        }
    }

    if (!empty($deadTokens)) {
        try {
            $ph = implode(',', array_fill(0, count($deadTokens), '?'));
            $pdo->prepare("UPDATE fcm_device_tokens SET is_active = 0 WHERE fcm_token IN ($ph)")->execute($deadTokens);
        } catch (Throwable $e) {
            // Ignore cleanup failure
        }
    }

    return [
        'status' => $sent > 0 ? 'sent' : 'failed',
        'sent' => $sent,
        'failed' => $failed,
        'error' => $sent > 0 ? null : trim((string)$lastError),
    ];
}

function sendFcmToStaffUserPhp(
    PDO $pdo,
    int $userId,
    string $title,
    string $body,
    array $data = [],
    bool $isUrgent = false
): array {
    if ($userId <= 0) {
        return ['status' => 'no_tokens', 'sent' => 0, 'failed' => 0, 'error' => null];
    }
    try {
        $stmt = $pdo->prepare(
            "SELECT fcm_token FROM fcm_device_tokens WHERE recipient_type = 'staff' AND user_id = ? AND is_active = 1"
        );
        $stmt->execute([$userId]);
        $tokens = $stmt->fetchAll(PDO::FETCH_COLUMN);
        $data['target_app'] = 'staff_app';
        return sendFcmToTokensPhp($pdo, $tokens, $title, $body, $data, $isUrgent);
    } catch (Throwable $e) {
        return ['status' => 'failed', 'sent' => 0, 'failed' => 0, 'error' => $e->getMessage()];
    }
}

function sendFcmToCustomerPhp(
    PDO $pdo,
    int $customerId,
    string $title,
    string $body,
    array $data = [],
    bool $isUrgent = false
): array {
    if ($customerId <= 0) {
        return ['status' => 'no_tokens', 'sent' => 0, 'failed' => 0, 'error' => null];
    }
    try {
        $stmt = $pdo->prepare(
            "SELECT fcm_token FROM fcm_device_tokens WHERE recipient_type = 'customer' AND customer_id = ? AND is_active = 1"
        );
        $stmt->execute([$customerId]);
        $tokens = $stmt->fetchAll(PDO::FETCH_COLUMN);
        $data['target_app'] = 'customer_app';
        return sendFcmToTokensPhp($pdo, $tokens, $title, $body, $data, $isUrgent);
    } catch (Throwable $e) {
        return ['status' => 'failed', 'sent' => 0, 'failed' => 0, 'error' => $e->getMessage()];
    }
}
