# Firebase Push Notifications (FCM) Setup Guide — WoodCraft Staff App

Push notifications are fully wired in **`staff_app`** (Owner, Sales, Production) and **`php_api`** (pure-PHP FCM HTTP v1 API, zero Composer packages).  
Follow these 3 quick steps to activate live push notifications when the app is closed or in the background.

---

## Step 1: Create Firebase Project & Download `google-services.json` (Android App)

1. Go to [Firebase Console](https://console.firebase.google.com/) and create a new project (e.g. **WoodCraft Staff**).
2. Click **Add App → Android**.
3. Enter the exact Android package name:
   - **`com.woodendoor.wooden_staff_app`**
4. Download **`google-services.json`**.
5. Place it at:
   - `staff_app/android/app/google-services.json`
6. Rebuild the Staff App (`flutter build apk --release` or `flutter run`).
   - Gradle automatically enables the `com.google.gms.google-services` plugin as soon as `google-services.json` is present.

---

## Step 2: Download Firebase Service Account JSON (PHP Backend / cPanel)

1. In Firebase Console, open **Project Settings (gear icon) → Service accounts**.
2. Click **Generate new private key** → download the `.json` file.
3. Rename it to **`firebase-service-account.json`** and upload it to your cPanel server inside the `php_api/` folder:
   - `php_api/firebase-service-account.json`
   - *(This file is gitignored so your private key is never pushed to GitHub.)*
4. Upload the updated PHP files (`config.php`, `helpers/db.php`, `helpers/fcm.php`, `helpers/notifications.php`, `routes/notifications.php`, `routes/production.php`) to cPanel.
   - The `user_fcm_tokens` table is created automatically on the next API request.

---

## Step 3: Add cPanel Cron Job (for 9:00 PM Red Alerts & Scheduled Reminders)

Instant events (**New Job Assigned**, **Workshop Blocker Flagged**) push immediately when created.  
For time-based alerts (**9:00 PM Red Alerts**, **Scheduled Process Dates**, **Custom Reminders**, **2-Day Pre-Delivery Alerts**, **Delivery Date Reached**) to push even when every staff app is closed, add one **cPanel Cron Job** running every **15 minutes** (`*/15 * * * *`):

```bash
curl -s "https://ttbilling.in/woodcraft/api/notifications/cron?key=woodcraft_fcm_cron_2026_secret" > /dev/null 2>&1
```

*(Change `FCM_CRON_KEY` in `php_api/config.php` to your own secret string if desired.)*

---

## Quick Verification

1. Log in on the rebuilt Staff App and allow notification permission when prompted.
2. You can test instant push delivery via:
   - `POST https://ttbilling.in/woodcraft/api/notifications/test-push` (with your staff `Authorization: Bearer <token>` header)
   - Or assign a new order to Production / flag a Workshop Blocker and watch the notification arrive even when the app is completely closed!
