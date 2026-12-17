# GoMingle app (Mingler)

The Android app for Minglers: find interest tables at restaurants, join one, pay upfront (held in escrow until the table is confirmed) and turn up for the meal. Built with Flutter; delivered as an APK.

| | |
|---|---|
| Stack | Flutter (stable channel), Dart 3, Clean Architecture (data / domain / presentation per feature), flutter_bloc Cubits with freezed states, fpdart `Either`, Dio, get_it, go_router, easy_localization, Hive, flutter_secure_storage, flutter_map |
| Flavors | `production` (com.gomingle.customer), `staging` (.stg), `development` (.dev); they install side by side |
| API | `https://gomingle-api.vercel.app/mingler/api/v1/` (production and staging); `http://10.0.2.2:4000/mingler/api/v1/` (development, the emulator reaching a local API). Override with `--dart-define=API_BASE_URL=...` |
| Tests | `flutter test` (unit and widget); app flows against the API with `integration_test` on an Android emulator |
| Builds | GitHub Actions (`.github/workflows/mingler.yml`) |

## Run it

Needs Flutter (stable) and the Android SDK.

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # freezed and json_serializable code
flutter run --flavor development -t lib/main_development.dart   # against a local API
flutter run --flavor production  -t lib/main_production.dart    # against the live API
```

| Command | |
|---|---|
| `flutter analyze` | Static analysis (`very_good_analysis`) |
| `flutter test` | Unit and widget tests |
| `flutter build apk --release --flavor production -t lib/main_production.dart` | Release APK in `build/app/outputs/flutter-apk/` |

## Getting the APK

Every pull request that touches this folder runs the **Mingler app** workflow: analysis, tests, then the production and staging APKs as a downloadable artifact. Each merge to `main` also publishes them on the repository's **Releases** page as `mingler-v<version>`.

Release builds are signed with the debug key until a release keystore is added to the repository secrets (`ANDROID_KEYSTORE_*`). They install fine for testing; the Play Store needs the real key.

## What the app does (Sprint 5)

| Story | Screens | API |
|---|---|---|
| GM-1, GM-2 Sign-up and log-in | Welcome, number or email, optional email, code, then name, date of birth, gender, interests, culinary restrictions, cuisines; location and notification permission; account suspended | `POST auth/code`, `auth/verify`, `auth/register`, `auth/refresh`, `auth/logout` |
| GM-3 Profile | Profile tab (photo, details, interests, eating preferences, dark mode, logout) and the edit screens | `GET/PATCH me`, `PUT/DELETE me/photo`, `GET catalog` |
| GM-9 Discovery | Home: Happening Now (today, this week, this month), Curated for you, Near Me (1, 10, 50 km) | `GET tables` |
| GM-10 Search | Search with recent searches and cuisine filters | `GET tables?q=`, `GET restaurants?q=` |
| GM-11, GM-12 Listing and detail | Restaurant cards and the restaurant page (photos, about, amenities, hours, menu, contact, this week's tables) | `GET restaurants`, `GET restaurants/:id` |
| GM-13 Map | Explore: OpenStreetMap with restaurant pins, reloaded as the map moves | `GET restaurants/map` |
| GM-367, GM-373 Continue with Google | Welcome and log-in: Android's own Google account sheet over the app (no browser); signs in, or starts onboarding with the email verified and the name prefilled | `POST auth/google` (fallback: `GET auth/google`, `POST auth/google/complete`, `auth/google/claim`) |
| GM-368 Privacy Policy and Terms | Read inside the app from Welcome and Profile; the text is copied from the Admin Panel's public pages by `tool/sync_legal.ts` | none (bundled in `assets/legal/`) |
| GM-375 Location | Home's location line names the area ("Phase 8, Karachi"); Edit profile's "Use my current location" fills City and Area | `GET places/reverse` |
| GM-369 Interests | At least 3, no upper limit (the list itself is managed in the Admin Panel) | `GET catalog` |

Sign-in has no password: the Mingler types a mobile number or an email and gets a 6-digit code, sent to every way the account can be reached (text message and email). No SMS provider is paid for, so texts are written to the API's log (and `sms_log`); while no email provider is set, the demo code `123456` also works. Guests can browse Home, Explore and restaurants without an account.

**Continue with Google (stays inside the app).** The app uses `google_sign_in` (Android Credential Manager): Google's account sheet opens over GoMingle, and its ID token, issued for GoMingle's web client (`ApiEnvironment.googleServerClientId`, the same client as the Partner Portal), goes to `POST /mingler/api/v1/auth/google`. For that, Google Cloud needs an **Android** OAuth client per build, in the same project as the web client:

| Build | Package name | SHA-1 |
|---|---|---|
| Production | `com.gomingle.customer` | `66:9E:E3:78:DD:0E:8A:BB:F4:64:FA:19:9B:1F:CE:2A:04:57:FE:1E` |
| Staging | `com.gomingle.customer.stg` | same |
| Development | `com.gomingle.customer.dev` | same |

Every build (debug, CI, release) is signed with the team key `android/app/gomingle-team.p12`, so the SHA-1 never changes and a new APK installs over the old one. The app is shared as an APK within the team, so this key is not secret; a store release would use its own keystore through `ANDROID_KEYSTORE_*`.

On a phone that cannot show the account sheet, Google opens in a tab inside the app (`GET auth/google?state=…`). That page hands Google's answer to the API and returns with `gomingle://signed-in`, and the app collects the result from `POST auth/google/claim`. This path needs `https://gomingle-api.vercel.app` under **Authorised JavaScript origins** of the web client.

**Legal pages.** After changing the Admin Panel's `modules/legal/content`, run `npx tsx Development/Mingler/tool/sync_legal.ts` from the repo root (with the Backend's dev dependencies installed) and commit `assets/legal/`.

## App icon and launch screen

The icon is the brand mark (a round table with one open seat) on the dark brand colour `#14102A`, never with a white margin. Where the phone cuts the shape itself (the Android adaptive icon with its monochrome layer for themed icons, the iOS app icon sets, the Play Store and maskable web icons) the square is filled edge to edge and the system rounds it. Where the file is the final shape (legacy Android icons, web icons) it is a smooth squircle with transparent corners. Staging and development builds show a small **STG** / **DEV** label. The Android launch screen is the same dark colour, so the app never flashes white on start.

To change it, edit `tool/generate_icons.py` and run `python3 tool/generate_icons.py` (needs `pip install cairosvg pillow`), then commit the generated files.

## Layout

```
lib/
  main_<flavor>.dart   entry point per flavor
  bootstrap.dart       start-up: localisation, cache, dependencies, bloc observer
  app/                 the app widget, router (session-driven redirects), bottom navigation
  core/                config, dependency injection, errors and failures, Dio client with token
                       refresh, theme tokens from Figma, shared widgets, validators, formatters
  features/<feature>/  data (datasources, models, repositories), domain (entities,
                       repositories, use cases), presentation (bloc, pages, widgets)
                       auth, catalog, discovery, profile, permissions
assets/                fonts (Poppins, Bricolage Grotesque), translations
test/                  unit and widget tests, mirroring lib/
android/               Gradle (Kotlin DSL), flavors and signing
```

Generated files (`*.freezed.dart`, `*.g.dart`) are not committed; CI and the run steps above create them.

## Conventions

- Screens read colours with `context.gm` and type from `GmText`; tokens (Figma variables) live in `core/theme/`.
- Strings go through `easy_localization` (`assets/translations/`).
- Each change is logged in the version history in the root `README.md` and on Jira.
