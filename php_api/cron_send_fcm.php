<?php
// WoodCraft Scheduled Firebase Push Notification Runner (cPanel Cron Script)
//
// Suggested cPanel Cron Job (every 15 minutes):
//   */15 * * * * /usr/local/bin/php /home/YOUR_CPANEL_USER/public_html/woodcraft/api/cron_send_fcm.php >/dev/null 2>&1
//
// Or via HTTP Cron:
//   GET https://ttbilling.in/woodcraft/api/notifications/cron?key=woodcraft_fcm_cron_2026
date_default_timezone_set('Asia/Kolkata');

require_once __DIR__ . '/config.php';
require_once __DIR__ . '/helpers/db.php';
require_once __DIR__ . '/helpers/constants.php';
require_once __DIR__ . '/helpers/notifications.php';

$pdo = getDb();
$summary = syncDeliveryNotificationsPhp($pdo);

if (PHP_SAPI === 'cli') {
    echo '[' . date('Y-m-d H:i:s') . '] FCM Sync Complete: ' . json_encode($summary, JSON_UNESCAPED_UNICODE) . PHP_EOL;
} else {
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode([
        'success' => true,
        'server_time' => date('Y-m-d H:i:s'),
        'summary' => $summary,
    ], JSON_UNESCAPED_UNICODE);
}
