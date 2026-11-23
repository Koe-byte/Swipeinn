# Swipeinn

A Flutter rental app for Android and web. Renters swipe through places, owners
review interest, and a match opens a private chat for arranging a viewing.

## Run from a fresh clone

Install Git and **Flutter 3.47.9** (includes Dart 3.13.7). For web, install
Chrome; for Android, install Android Studio and the Android SDK. Use
`flutter doctor` to check the platform you plan to run.

```powershell
git clone https://github.com/Koe-byte/Swipeinn.git
cd Swipeinn
flutter pub get
Copy-Item supabase.env.example.json supabase.env.json
```

On macOS/Linux, use `cp` instead of `Copy-Item`. In `supabase.env.json`, set
`SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` to the **development project's**
URL and publishable key from the Supabase dashboard. Ask a maintainer for the
team's development configuration, or [set up your own project](docs/SUPABASE_SETUP.md).
The local config is gitignored. Never put a service-role or secret key in the app.

**Web**

```powershell
flutter run -d chrome --dart-define-from-file=supabase.env.json
```

**Android** — start an emulator or connect an unlocked phone with USB debugging
enabled. Replace `<device-id>` with the ID printed by the first command:

```powershell
flutter devices
flutter run -d <device-id> --dart-define-from-file=supabase.env.json
```

If a Xiaomi phone reports `INSTALL_FAILED_USER_RESTRICTED` after the APK is
built, enable **Developer options → Install via USB**, then retry and accept the
install prompt on the phone.

## Verify a change

```powershell
flutter analyze
flutter test
```

The tests use fake repositories and do not require a Supabase project. For a
manual end-to-end check, use two development accounts: publish a listing with
one, like it with the other, then approve the interest to open a match.

## Where things live

- `lib/features/` — authentication, rental discovery, listings, matches and profile.
- `lib/core/` — navigation, theme and shared services, including the offline cache.
- `test/` — unit and widget tests.
- `supabase/migrations/` — database schema, access policies and storage setup.
- [Backend setup](docs/SUPABASE_SETUP.md) · [Flutter toolchain](docs/TOOLCHAIN.md) ·
  [Architecture decisions](docs/adr/) · [Contributing](CONTRIBUTING.md)
