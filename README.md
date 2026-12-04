# MacroForge

A dark-mode macro-tracking app built with Flutter. Food data, user accounts,
and admin authentication use a PHP/MySQL API running in XAMPP. Daily food logs
are stored locally per account and automatically reset at local midnight.

## Run it

This archive contains `lib/`, `assets/`, `test/` and `pubspec.yaml`. Generate the platform folders once, then run:

```bash
cd macroforge
flutter create . --project-name macroforge --platforms=android,ios
flutter pub get
flutter run
```

Needs a recent Flutter stable (Dart 3.6+). `DropdownButtonFormField.initialValue` requires Flutter 3.33 or newer.

## Flow

```
Goal Onboarding ──Continue──▶ Sign Up ──Create Account──▶ Dashboard
       │                                                  │  ▲
       └──Log in──▶ Sign Up (login mode)                  ├──Add Food──▶ Food Selection
                                                          │                │
                                                          └──Weight Tracker└──Add to Log
                                                               menu ▸ Admin portal
Admin Login ──Authenticate──▶ Admin Food Addition ──▶ Back to Dashboard / Onboarding
```

Admin demo credentials: **ADMIN001** / **forge2026** (see `lib/state/app_state.dart`).

## Structure

```
assets/foods/              eight bundled starter food photos
images/                    food-photo-attributions.md
lib/
  main.dart                 app root + AppScope (InheritedNotifier state)
  routes.dart               route names, guards, fade+slide transition, helpers
  theme/                    colours, text styles, ThemeData, category styling
  models/                   FoodItem, LogEntry, UserProfile
  state/app_state.dart      user, food database, daily log, admin session
  utils/                    formatting + form validators
  widgets/                  GradientButton, AppTextField, CalorieRing, MacroBar,
                            FoodCard, serving bottom sheet, ...
  screens/                  onboarding, account, dashboard, food and admin pages
```

The eight starter foods are shared through the API. Admin-added foods can
include a photo uploaded from the device. Daily log entries sync to the API,
are cached on the device, and are scoped to the local calendar day.
The bundled starter photo credits are listed in
`images/food-photo-attributions.md`.

## Connect to XAMPP

1. Start **Apache** and **MySQL** in the XAMPP Control Panel.
2. Copy the contents of `backend\macroforge_api` into
   `C:\xampp\htdocs\macroforge_api`. Keep your existing `db_connect.php`; the
   API uses that file to connect to MySQL.
3. In phpMyAdmin, select the existing **MACRO FORGE** database and import
   `backend\macroforge_api\schema.sql`. It adds the serving-size and image
   columns and inserts the eight starter foods. Run this SQL only once. If
   you already applied the previous schema, import
   `backend\macroforge_api\food_images_migration.sql` instead; do not run both.
   The migration replaces the legacy starter set with eight foods and keeps
   other admin-added foods.
4. In the same database, import `backend\macroforge_api\auth_schema.sql`. It
   creates admin-session storage and seeds the development admin account.
5. Import `backend\macroforge_api\daily_log_schema.sql` to create daily log
   storage. Copy `daily_log.php` with the other API files when deploying.
6. Import `backend\macroforge_api\user_weight_goal_migration.sql` to add user
   goals and height/weight fields. Copy the updated `auth.php` when deploying.
7. Make sure Apache can write to `C:\xampp\htdocs\macroforge_api\uploads`.
   Admin uploads accept JPEG, PNG, and WebP files up to 5 MB. If PHP's upload
   limits are lower, set `upload_max_filesize` to `5M` and `post_max_size` to
   at least `6M` in `php.ini`, then restart Apache.
8. On an Android emulator, run the app with its default API URL:

   ```bash
   flutter run
   ```

   The default `http://10.0.2.2/macroforge_api` address reaches the Windows
   host from the standard Android emulator.
9. On a physical phone, connect it to the same Wi-Fi as the PC, find the PC's
   IPv4 address with `ipconfig`, then pass that address when launching Flutter:

   ```bash
   flutter run --dart-define=API_BASE_URL=http://YOUR_PC_IP/macroforge_api
   ```

   Allow Apache through Windows Firewall if the phone cannot reach it.
10. Confirm the API responds by opening
   `http://YOUR_HOST/macroforge_api/get_foods.php` in a browser. It should show
   a JSON array.

User registration saves account targets and a one-way password hash; the login
screen checks those credentials against MySQL. Admin login is also checked against MySQL, and its temporary token is
required to add foods. User logins receive a separate token for syncing daily
entries and weight updates; these tokens expire after 24 hours. Users can
adjust their weight on the dashboard and optionally recalculate their daily
calorie and macro targets.

The development admin credentials are **ADMIN001** / **forge2026**. Change
them before using this beyond local development. The API permits cross-origin
requests for local Flutter web testing; use HTTPS and production CORS settings
before public deployment.
