# Prisma Pour — Flutter Web + Android

This is the **real Flutter port** of Prisma Pour, not a WebView wrapper. The existing JavaScript game in `../docs/` remains live while this implementation is compared and tested.

- `lib/game/`: deterministic rules, solver, score and replay; same 13 boards as the Worker.
- `lib/services/`: browser-compatible progress keys, native local storage, and leaderboard HTTP client.
- `lib/ui/`: painted bottles, controls, rankings and completion UI.
- Android package ID: `dev.perinidev.prisma_pour`. Do not change after first Play upload.

## Verification

Use Flutter 3.50.3 / Dart 3.14.3 (or a compatible newer version):

```sh
flutter pub get
flutter analyze
flutter test test/widget_test.dart
dart test/game_test.dart
dart test/progress_store_test.dart
dart test/leaderboard_client_test.dart
flutter build web --release --base-href /prisma-pour/flutter/
```

GitHub Actions also builds a signed Android App Bundle, using repository secrets `PRISMA_UPLOAD_KEYSTORE_B64`, `PRISMA_UPLOAD_STORE_PASSWORD`, and `PRISMA_UPLOAD_KEY_PASSWORD`. The upload key is **never committed**. The original upload keystore is kept locally under `~/.local/share/prisma-pour/signing/` with restrictive permissions. Make an independent encrypted backup before relying on it for long-term releases. The Play Console's own app signing certificate may differ from the upload certificate.

The Flutter Web preview belongs at `/prisma-pour/flutter/` on the same `engperini.github.io` origin to read existing browser nickname/progress. Native Android has separate app storage; it cannot access a nickname's browser UUID automatically. Ranking requires internet and prior name registration; local gameplay does not. No advertising or in-app purchase is activated in this build—those require real AdMob and Play Console product configuration and policy review before production.

The current JavaScript game at `/prisma-pour/` must not be replaced until both web and Android are tested against its gameplay, ranking and animations. Store assets and listing draft are in `../release/store/`.
