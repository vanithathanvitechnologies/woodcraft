<?php
// cPanel MySQL Database Configuration
// Update these 4 values with your cPanel MySQL database details
if (!defined('DB_HOST')) define('DB_HOST', 'localhost');
if (!defined('DB_PORT')) define('DB_PORT', '3306');
if (!defined('DB_NAME')) define('DB_NAME', 'wooden_door_db');
if (!defined('DB_USER')) define('DB_USER', 'root');
if (!defined('DB_PASS')) define('DB_PASS', '');

// JWT Security Secret (change to a random string in production)
define('JWT_SECRET', 'wooden_door_super_secret_jwt_key_2026');
define('JWT_EXPIRES_SECONDS', 7 * 24 * 60 * 60); // 7 days

// Automatic OTP Verification for Customer App (true = auto-fill & auto-verify)
define('AUTO_VERIFY_OTP', true);

// Optional: Google Gemini API Key for Generative AI Door Combining
// Leave empty ('') to use the built-in photorealistic PHP catalog photo compositor
define('GEMINI_API_KEY', '');
define('GEMINI_IMAGE_MODEL', 'gemini-2.5-flash-image');

// Optional: Firebase Cloud Messaging (FCM HTTP v1) Service Account
// You can either upload firebase_service_account.json into php_api/, OR paste it in Admin Panel -> Master Settings
define('FIREBASE_SERVICE_ACCOUNT_PATH', __DIR__ . '/firebase_service_account.json');
define('FIREBASE_SERVICE_ACCOUNT_JSON', '');
define('FCM_CRON_SECRET', 'woodcraft_fcm_cron_2026');
