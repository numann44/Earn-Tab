# Development

## Local checks

Use the pinned CI toolchain (Flutter 3.41.9 / Dart 3.11.5):

```sh
flutter pub get
flutter gen-l10n
dart format lib test tool
flutter analyze --no-pub
flutter test --no-pub --coverage
flutter build web --target lib/preview.dart --no-pub
```

The generated `lib/l10n/app_localizations*.dart` files are retained in this source snapshot. Edit ARB inputs and regenerate them; do not manually change generated translations.

## Screenshots

The capture harness renders the real screen widgets at 430 × 932 logical pixels, using sample data from `lib/preview.dart`. It does not synthesize or redraw the application UI. Dates are relative to the capture day; these are documentation images, not stable pixel-regression baselines.

Set `SCREENSHOT_FONT` to the Flutter SDK's bundled Roboto font:

```sh
flutter test tool/capture_screenshots_test.dart --update-goldens \
  --dart-define=SCREENSHOT_FONT=/absolute/path/to/flutter/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf
```

Inspect all four resulting images in `docs/images/` before committing. The font is read from the SDK and is not redistributed by this repository. Icon glyphs are loaded from the application bundle.

## Test coverage

- Earnings, tips, and planned-shift exclusion.
- Daily, weekly, monthly, and explicit date-range totals.
- Expense grouping, rounding, percentages, numeric bounds, and input validation.
- Four-screen offline preview navigation without Firebase or store initialization.

The screen smoke test uses a wide viewport because Flutter's default test font has different metrics from the device fonts. The documentation capture uses the actual Roboto font and asserts that the mobile render produces no framework exceptions.

## Verification boundaries

Formatting, analysis, unit/widget tests, and the offline web build are automated. The dashboard has a separate production-bundle build check. These do not verify a live Firebase project or a store transaction.

Before shipping a store update, test the full application with your development Firebase project and sandbox store accounts. In particular, exercise sign-in/account linking, email changes, offline reconciliation, purchase restoration, premium expiry, promotional-code redemption, and native background behavior. Store releases and backend rule deployment are separate operations from publishing source code.

One narrowly scoped analyzer suppression remains around Firebase Auth's deprecated `updateEmail` call. Migrating to verification-before-change also requires adjusting profile synchronization and the confirmation UI; that account-flow migration is not represented as completed here.

## Repository maintenance

Keep one canonical copy of each source file. Do not commit dependency folders, build output, signing files, archive exports, local analysis logs, or editor session state. The agency example lives only in `examples/agency-dashboard/`; the local `dashboard-web-share` duplicate is not part of the published structure.

Prefer small, behavior-focused changes with a regression test for a real failure. The codebase still has large screens and a broad authentication provider; extract responsibilities when a change requires it, while keeping the published app identifiers stable.
