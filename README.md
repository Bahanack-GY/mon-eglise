# MyChurch

Modern Flutter app for church engagement: authentication, church discovery, announcements, quests/campaigns, and donations. Includes robust API client with token refresh, theming, and localization scaffolding.

## Features
- Authentication with access/refresh tokens (auto refresh and session handling)
- Church browse/follow/subscribe flows
- Quests/campaigns listing and contributions
- Announcements feed
- Donation workflow with provider/phone capture
- Light/Dark theme with `Provider` state management

## Tech Stack
- **Flutter** (Material 3, theming in `lib/main.dart`)
- **State management**: `provider`
- **HTTP client**: `http`
- **Local storage**: `shared_preferences`
- **Query utilities**: `fquery` (available for data fetching patterns)
- **Optional Firebase**: `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage` (not required for basic API usage)
- **Codegen**: `build_runner`, `json_serializable` (for models if/when used)

## API Integration
Centralized in `lib/services/api_service.dart` with:
- **Base URL**: resolved via `AppConstants.baseUrl` → `Environment.baseUrl` (defaults to `https://mychurch.evols.online/api/v1`).
- **Auth headers**: `Authorization: Bearer <token>` automatically added when logged in.
- **Auto token refresh**: 401 responses trigger refresh using `refreshToken`; upon success the original request is retried. On failure, the user is redirected to `/login` via a global `navigatorKey`.
- **Persistent session**: tokens and user data stored in `shared_preferences`.
- **Unified response shape**: all requests return `{ success, data?, message?, statusCode?, needsLogin? }`.

Key endpoints (see `lib/utils/constants.dart`):
- Auth: `/auth/login`, `/auth/register`, `/auth/logout`, `/auth/refresh`
- User: `/user/profile`
- Churches: `/churches`
- Quests: `/quests`
- Announcements: `/announcements`
- Contributions: `/contributions`

Common flows:
```text
login(email, password) → saves accessToken/refreshToken and user
getProfile() → GET /user/profile with auth
makeDonation({ campaignId, amount, message?, isAnonymous?, paymentProvider, paymentPhone }) → POST /donations
```

## Environment Configuration
`lib/config/environment.dart` determines the active environment and base URL.
- Current default base URL: `https://mychurch.evols.online/api/v1`.
- Build-time environment can be supplied via `--dart-define` if wired (see file for placeholders). Example command when supported:
```bash
flutter run --dart-define=ENV=development
```

## Project Structure
- `lib/main.dart`: App entry, theme setup, global `navigatorKey`, routes.
- `lib/services/api_service.dart`: HTTP client, auth, refresh, helpers.
- `lib/utils/constants.dart`: API endpoints, storage keys, base URL accessor.
- `lib/config/environment.dart`: Environment and base URL resolution.
- `lib/providers/*`: `LanguageProvider`, `ThemeProvider`.
- `lib/components/*`, `lib/pages/*`, `lib/models/*`: UI and data models.

## Getting Started
1) Install Flutter and set up platforms (Android/iOS/Web/Desktop).
2) Install dependencies:
```bash
flutter pub get
```
3) Run the app (example for Android emulator):
```bash
flutter run
```

## Build
```bash
# Android
flutter build apk

# iOS (on macOS with Xcode configured)
flutter build ios

# Web
flutter build web
```


