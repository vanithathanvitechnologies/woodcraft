<?php
/**
 * Pure-PHP Firebase Cloud Messaging (FCM HTTP v1 API) Helper
 * Zero external Composer dependencies — works out-of-the-box on cPanel PHP with openssl + curl.
 */

function fcmBase64UrlEncode(string $data): string {
    return rtrim(strtr(base64_encode($data), '+/', '-_'), '=');
}

function fcmLoadServiceAccountPhp(): ?array {
    static $cached = false;
    if ($cached !== false) {
        return $cached;
    }

    $path = defined('FCM_SERVICE_ACCOUNT_PATH')
        ? (string)FCM_SERVICE_ACCOUNT_PATH
        : (__DIR__ . '/../firebase-service-account.json');

    if ($path === '' || !is_file($path) || !is_readable($path)) {
        $cached = null;
        return null;
    }

    $raw = @file_get_contents($path);
    if ($raw === false) {
        $cached = null;
        return null;
    }

    $json = json_decode($raw, true);
    if (
        !is_array($json) ||
        empty($json['project_id']) ||
        empty($json['client_email']) ||
        empty($json['private_key'])
    ) {
        $cached = null;
        return null;
    }

    $cached = $json;
    return $cached;
}

function fcmIsConfiguredPhp(): bool {
    return fcmLoadServiceAccountPhp() !== null
        && function_exists('openssl_sign')
        && function_exists('curl_init');
}

function fcmGetAccessTokenPhp(): ?string {
    $sa = fcmLoadServiceAccountPhp();
    if ($sa === null || !function_exists('openssl_sign') || !function_exists('curl_init')) {
        return null;
    }

    $cacheFile = rtrim(sys_get_temp_dir(), '/\\') . '/woodcraft_fcm_oauth_' . md5((string)$sa['client_email']) . '.json';
    if (is_file($cacheFile)) {
        $cached = json_decode((string)@file_get_contents($cacheFile), true);
        if (is_array($cached) && !empty($cached['access_token']) && ((int)($cached['expires_at'] ?? 0)) > (time() + 120)) {
            return (string)$cached['access_token'];
        }
    }

    $now = time();
    $header = fcmBase64UrlEncode(json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
    $tokenUri = !empty($sa['token_uri']) ? (string)$sa['token_uri'] : 'https://oauth2.googleapis.com/token';
    $claim = fcmBase64UrlEncode(json_encode([
        'iss' => (string)$sa['client_email'],
        'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
        'aud' => $tokenUri,
        'iat' => $now,
        'exp' => $now + 3600,
    ]));

    $unsigned = "$header.$claim";
    $signature = '';
    $ok = @openssl_sign($unsigned, $signature, (string)$sa['private_key'], OPENSSL_ALGO_SHA256);
    if (!$ok) {
        return null;
    }

    $jwt = $unsigned . '.' . fcmBase64UrlEncode($signature);

    $ch = curl_init($tokenUri);
    curl_setopt_array($ch, [
        CURLOPT_POST => true,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_TIMEOUT => 10,
        CURLOPT_HTTPHEADER => ['Content-Type: application/x-www-form-urlencoded'],
        CURLOPT_POSTFIELDS => http_build_query([
            'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
            'assertion' => $jwt,
        ]),
    ]);
    $resp = curl_exec($ch);
    $code = (int)curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);

    if ($resp === false || $code < 200 || $code >= 300) {
        return null;
    }

    $data = json_decode((string)$resp, true);
    if (!is_array($data) || empty($data['access_token'])) {
        return null;
    }

    $token = (string)$data['access_token'];
    $expiresIn = max(300, (int)($data['expires_in'] ?? 3600));
    @file_put_contents($cacheFile, json_encode([
        'access_token' => $token,
        'expires_at' => time() + $expiresIn,
    ]));

    return $token;
}

function fcmRegisterTokenPhp(PDO $pdo, int $userId, string $token, string $platform = 'android', ?string $deviceInfo = null): void {
    $token = trim($token);
    if ($userId <= 0 || $token === '') {
        return;
    }
    ensureAppSchemaPhp($pdo);
    $stmt = $pdo->prepare(
        'INSERT INTO user_fcm_tokens (user_id, fcm_token, platform, device_info)
         VALUES (?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE
           user_id = VALUES(user_id),
           platform = VALUES(platform),
           device_info = VALUES(device_info),
           updated_at = CURRENT_TIMESTAMP'
    );
    $stmt->execute([$userId, $token, substr(trim($platform) ?: 'android', 0, 20), $deviceInfo !== null ? substr(trim($deviceInfo), 0, 180) : null]);
}

function fcmUnregisterTokenPhp(PDO $pdo, int $userId, string $token): void {
    $token = trim($token);
    if ($token === '') {
        return;
    }
    ensureAppSchemaPhp($pdo);
    $stmt = $pdo->prepare('DELETE FROM user_fcm_tokens WHERE fcm_token = ? AND user_id = ?');
    $stmt->execute([$token, $userId]);
}

function fcmSendToTokenPhp(string $fcmToken, string $title, string $body, array $data = [], string $channelId = 'woodcraft_alerts'): array {
    $sa = fcmLoadServiceAccountPhp();
    if ($sa === null) {
        return ['ok' => false, 'reason' => 'not_configured'];
    }
    $accessToken = fcmGetAccessTokenPhp();
    if ($accessToken === null) {
        return ['ok' => false, 'reason' => 'oauth_failed'];
    }

    $strData = [];
    foreach ($data as $k => $v) {
        if ($v === null) continue;
        $strData[(string)$k] = is_bool($v) ? ($v ? '1' : '0') : (string)$v;
    }
    $strData['title'] = $title;
    $strData['body'] = $body;
    $strData['channel_id'] = $channelId;

    $payload = [
        'message' => [
            'token' => $fcmToken,
            'notification' => [
                'title' => $title,
                'body' => $body,
            ],
            'data' => $strData,
            'android' => [
                'priority' => 'HIGH',
                'notification' => [
                    'channel_id' => $channelId,
                    'sound' => 'default',
                    'click_action' => 'FLUTTER_NOTIFICATION_CLICK',
                ],
            ],
            'apns' => [
                'headers' => [
                    'apns-priority' => '10',
                ],
                'payload' => [
                    'aps' => [
                        'sound' => 'default',
                    ],
                ],
            ],
        ],
    ];

    $url = 'https://fcm.googleapis.com/v1/projects/' . rawurlencode((string)$sa['project_id']) . '/messages:send';
    $ch = curl_init($url);
    curl_setopt_array($ch, [
        CURLOPT_POST => true,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_TIMEOUT => 8,
        CURLOPT_HTTPHEADER => [
            'Authorization: Bearer ' . $accessToken,
            'Content-Type: application/json; charset=UTF-8',
        ],
        CURLOPT_POSTFIELDS => json_encode($payload),
    ]);
    $resp = curl_exec($ch);
    $code = (int)curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);

    if ($code >= 200 && $code < 300) {
        return ['ok' => true, 'status' => $code];
    }

    $respStr = (string)$resp;
    $isInvalidToken = ($code === 404)
        || (strpos($respStr, 'UNREGISTERED') !== false)
        || (strpos($respStr, 'registration-token-not-registered') !== false);

    return [
        'ok' => false,
        'status' => $code,
        'invalid_token' => $isInvalidToken,
        'error' => substr($respStr, 0, 300),
    ];
}

function fcmSendToUserPhp(PDO $pdo, int $userId, string $title, string $body, array $data = [], string $channelId = 'woodcraft_alerts'): int {
    if ($userId <= 0 || !fcmIsConfiguredPhp()) {
        return 0;
    }

    try {
        ensureAppSchemaPhp($pdo);
        $stmt = $pdo->prepare('SELECT fcm_token FROM user_fcm_tokens WHERE user_id = ?');
        $stmt->execute([$userId]);
        $tokens = $stmt->fetchAll(PDO::FETCH_COLUMN);
        if (!$tokens) {
            return 0;
        }

        $sent = 0;
        $delStmt = $pdo->prepare('DELETE FROM user_fcm_tokens WHERE fcm_token = ?');
        foreach ($tokens as $tok) {
            $res = fcmSendToTokenPhp((string)$tok, $title, $body, $data, $channelId);
            if (!empty($res['ok'])) {
                $sent++;
            } elseif (!empty($res['invalid_token'])) {
                $delStmt->execute([(string)$tok]);
            }
        }
        return $sent;
    } catch (Throwable $e) {
        return 0;
    }
}
