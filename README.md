<div align="center">
  <img src="assets/icons/logoearntab.png" alt="EarnTab logo" width="88">
  <h1>EarnTab</h1>
  <p>Know what you earned. Plan what you keep.</p>
  <p>Shift, income, expense, and savings tracking for Work and Travel students.</p>
  <p>
    <a href="https://play.google.com/store/apps/details?id=com.earntab.app">Google Play</a> ·
    <a href="https://apps.apple.com/app/earn-tab/id6760845380">App Store</a> ·
    <a href="https://earntab.io/">Website</a>
  </p>
  <img src="https://github.com/numann44/Earn-Tab/actions/workflows/flutter_checks.yml/badge.svg" alt="Flutter checks">
</div>

## Why I built it

Work and Travel students often combine hourly wages, tips, changing schedules, and several jobs. EarnTab brings those records together so students can see their net earnings and track progress toward a savings goal.

This repository contains the Flutter mobile application, its Android and iOS integrations, and a separate agency-dashboard prototype. The app supports English and Turkish. Repository documentation is in English.

## A look inside

<table>
  <tr>
    <td><img src="docs/images/home.png" alt="Net earnings and savings goal" width="230"></td>
    <td><img src="docs/images/expenses.png" alt="Expense limits and spending categories" width="230"></td>
    <td><img src="docs/images/shifts.png" alt="Completed and planned shifts" width="230"></td>
    <td><img src="docs/images/statistics.png" alt="Income and expense breakdown" width="230"></td>
  </tr>
  <tr><td align="center">Earnings</td><td align="center">Expenses</td><td align="center">Shifts</td><td align="center">Statistics</td></tr>
</table>

These images are rendered from the current Flutter screen widgets with fictional sample data. The preview adds a navigation shell; it does not connect to a customer account. [Reproduce the images](docs/DEVELOPMENT.md#screenshots).

## Try the interface without an account

With Flutter **3.41.9** installed:

```sh
git clone https://github.com/numann44/Earn-Tab.git
cd Earn-Tab
flutter pub get
flutter gen-l10n
flutter run -d chrome --target lib/preview.dart
```

The read-only gallery shows four real screens without initializing Firebase, requesting notification permissions, or opening the purchase flow. Switch screens with the bottom navigation; controls inside each screen are disabled. For the full application, follow the [setup guide](docs/SETUP.md).

## What the mobile app does

| Area | Implementation |
| --- | --- |
| Shift tracking | Live shift timer, manual entries, planned shifts, job-specific wages, and tips |
| Earnings | Daily, weekly, monthly, and all-time totals; planned shifts excluded from earned income |
| Expenses | Spending categories, period filters, and category-based limits |
| Savings goals | Target amount, target date, and progress based on net earnings |
| Statistics | Income, salary, tips, and expense visualizations |
| Financial assistant | Rule-based summaries and projections from recorded shifts and expenses |
| Accounts | Email/password, Google and Apple sign-in, profile and onboarding flows |
| Persistence | Firebase Authentication and Cloud Firestore, including offline persistence |
| Premium | Store purchase/restore UI and promotional-code flows |
| Native integrations | Android foreground shift service and an iOS ActivityKit extension |
| Localization | English and Turkish strings generated from ARB resources |

The financial assistant is a deterministic analysis feature. This project does not train or serve an ML model.

## Engineering map

```text
lib/
  main.dart                 Application startup and provider composition
  preview.dart              Account-free, read-only screen gallery
  core/                     Theme, constants, DI, calculations, shared UI
  data/
    constants/              Locations and Work and Travel job categories
    repositories/           Firestore access by domain
  models/                   Shift, expense, goal, profile, and onboarding data
  providers/                Authentication, shift, and language state
  screens/                  Product screens and onboarding
  services/                 Notifications, purchases, analytics sync, native bridge
  widgets/                  Dialogs, charts, and reusable components
  l10n/                     English/Turkish ARB files and generated Dart strings
android/                    Android app and foreground-service integration
ios/                        iOS app, shared ActivityKit types, widget extension
examples/agency-dashboard/  React/Vite prototype using sample data
test/                       Calculation regression tests and offline screen smoke test
tool/                       Reproducible screenshot capture
docs/                       Setup, architecture, development notes, and images
```

The code uses Provider for observable state and `get_it` for repository registration. It includes a `FirestoreService` facade used by existing screens; some screens still own filtering and presentation logic. [Architecture and data flow](docs/ARCHITECTURE.md) explains the current boundaries and tradeoffs.

## Quality checks

```sh
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze --no-pub
flutter test --no-pub --coverage
flutter build web --target lib/preview.dart --no-pub
```

GitHub Actions runs formatting, static analysis, tests, the offline preview build, and the dashboard build. It also uploads the preview and coverage report as downloadable workflow artifacts. Analysis warnings fail CI.

Tests cover earnings and tips, planned-shift exclusion, period totals, number formatting, validation, and rendering all four preview screens without backend initialization. These checks do not replace device testing of authentication, notifications, purchases, or background execution.

## Agency dashboard prototype

The [React dashboard](examples/agency-dashboard/README.md) explores agency, student, regional, and employer views. It uses mock students and local browser state. It is **not connected to the mobile app's Firestore data**, and its sample login is not production authentication.

## Read more

- [Local setup and platform configuration](docs/SETUP.md)
- [Architecture, data model, and technical decisions](docs/ARCHITECTURE.md)
- [Development, screenshots, and verification boundaries](docs/DEVELOPMENT.md)
- [Contributing](CONTRIBUTING.md)

## Ownership

Mobile and web software by **Ahmet Numan Şahin**. Product testing, marketing, and agency outreach with **Ata Ayberk Köroğlu**.

This public repository is provided for portfolio review. No open-source license is granted; application branding and source remain with their respective owners.
