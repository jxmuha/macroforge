# MacroForge

A dark-mode macro-tracking app built with Flutter. Food data, user accounts,
and admin authentication use a PHP/MySQL API running in XAMPP. The daily food
log is still demo-only and stored in memory.

## Run it

This archive contains `lib/`, `test/` and `pubspec.yaml`. Generate the platform folders once, then run:

```bash
cd macroforge
flutter create . --project-name macroforge --platforms=android,ios
flutter pub get
flutter run
```

Needs a recent Flutter stable (Dart 3.6+). `DropdownButtonFormField.initialValue` requires Flutter 3.33 or newer.

## Flow

```
Sign Up ──Create Account──▶ Dashboard ──Add Food──▶ Food Selection
   │                           │  ▲                       │
   │ Admin Login               │  └──── Add to Log ───────┘
   ▼                           │ menu ▸ Admin portal
Admin Login ──Authenticate──▶ Admin Food Addition ──▶ Back to Dashboard / Sign Up
```

Admin demo credentials: **ADMIN001** / **forge2026** (see `lib/state/app_state.dart`).

## Structure

```
lib/
  main.dart                 app root + AppScope (InheritedNotifier state)
  routes.dart               route names, guards, fade+slide transition, helpers
  theme/                    colours, text styles, ThemeData, category styling
  models/                   FoodItem, LogEntry, UserProfile
  data/mock_foods.dart      20 pre-loaded foods (Chicken, Rice, Omena, Eggs, ...)
  state/app_state.dart      user, food database, daily log, admin session
  utils/                    formatting + form validators
  widgets/                  GradientButton, AppTextField, CalorieRing, MacroBar,
                            FoodCard, serving bottom sheet, ...
  screens/                  the five pages
```

Foods fetched from and added to the API appear on the Food Selection page;
the daily food log remains in memory.

## Connect to XAMPP

1. Start **Apache** and **MySQL** in the XAMPP Control Panel.
2. Copy `bootstrap.php`, `get_foods.php`, `admin_add_food.php`, and `auth.php`
   from `backend\macroforge_api` into `C:\xampp\htdocs\macroforge_api`. Keep
   your existing `db_connect.php`; the API uses that file to connect to MySQL.
3. In phpMyAdmin, select the existing **MACRO FORGE** database and import
   `backend\macroforge_api\schema.sql`. It adds the `serving_size` column to
   `food_items` and inserts the app's sample foods. Run this SQL only once.
4. In the same database, import `backend\macroforge_api\auth_schema.sql`. It
   creates admin-session storage and seeds the development admin account.
5. On an Android emulator, run the app with its default API URL:

   ```bash
   flutter run
   ```

   The default `http://10.0.2.2/macroforge_api` address reaches the Windows
   host from the standard Android emulator.
6. On a physical phone, connect it to the same Wi-Fi as the PC, find the PC's
   IPv4 address with `ipconfig`, then pass that address when launching Flutter:

   ```bash
   flutter run --dart-define=API_BASE_URL=http://YOUR_PC_IP/macroforge_api
   ```

   Allow Apache through Windows Firewall if the phone cannot reach it.
7. Confirm the API responds by opening
   `http://YOUR_HOST/macroforge_api/get_foods.php` in a browser. It should show
   a JSON array.

User registration saves account targets and a one-way password hash; the login
screen checks those credentials against MySQL. Admin login is also checked
against MySQL, and its temporary token is required to add foods. The daily
food log is still local-only.

The development admin credentials are **ADMIN001** / **forge2026**. Change
them before using this beyond local development. The API permits cross-origin
requests for local Flutter web testing; use HTTPS and production CORS settings
before public deployment.
