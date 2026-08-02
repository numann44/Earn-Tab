# EarnTab

<p align="center">
  <strong>Shift, earnings, expense, and goal tracking for Work and Travel students.</strong>
</p>

<p align="center">
  <a href="https://play.google.com/store/apps/details?id=com.earntab.app"><img alt="Google Play" src="https://img.shields.io/badge/Google_Play-Live-2ea44f?logo=googleplay&logoColor=white"></a>
  <a href="https://apps.apple.com/app/earn-tab/id6760845380"><img alt="App Store" src="https://img.shields.io/badge/App_Store-Live-0D96F6?logo=appstore&logoColor=white"></a>
  <a href="https://earntabpanel.netlify.app/"><img alt="Agency Analytics Panel" src="https://img.shields.io/badge/Agency_Panel-Live-7c3aed?logo=netlify&logoColor=white"></a>
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-Dart-02569B?logo=flutter&logoColor=white">
  <a href="https://github.com/numann44/Earn-Tab/actions/workflows/flutter_checks.yml"><img alt="Flutter checks" src="https://github.com/numann44/Earn-Tab/actions/workflows/flutter_checks.yml/badge.svg"></a>
</p>

EarnTab is a production mobile application built for students working hourly jobs during Work and Travel programs. It brings shift planning, earnings, tips, expenses, budgets, and financial goals into one bilingual Flutter app. Aggregated usage data also powers a separate agency analytics panel for regional and job-market insights.

## Product

- **Mobile app:** [Google Play](https://play.google.com/store/apps/details?id=com.earntab.app) · [App Store](https://apps.apple.com/app/earn-tab/id6760845380)
- **Agency analytics panel:** [earntabpanel.netlify.app](https://earntabpanel.netlify.app/)
- **Languages:** English and Turkish
- **Platforms:** Android and iOS

## Screenshots

<p align="center">
  <img src=".github/assets/screenshots/home.png" alt="EarnTab earnings dashboard" width="22%">
  <img src=".github/assets/screenshots/expenses.png" alt="EarnTab expense limits" width="22%">
  <img src=".github/assets/screenshots/shifts.png" alt="EarnTab shift calendar" width="22%">
  <img src=".github/assets/screenshots/statistics.png" alt="EarnTab statistics" width="22%">
</p>

## Core Features

| Area | What it does |
|---|---|
| **Shift tracking** | Records completed and planned shifts, working hours, hourly rates, and tips. |
| **Earnings dashboard** | Shows daily, weekly, monthly, yearly, and all-time income summaries. |
| **Expense management** | Organizes expenses by category and tracks daily, weekly, and monthly limits. |
| **Statistics** | Visualizes income, expenses, hourly earnings, and work patterns with interactive charts. |
| **Financial assistant** | Produces transparent, data-driven forecasts from the user's own shift and expense history. |
| **Goals** | Tracks earning targets and progress over time. |
| **Notifications** | Schedules shift reminders, goal alerts, daily reminders, and premium-expiry warnings. |
| **Cloud sync** | Uses Firebase Authentication and Cloud Firestore with offline persistence. |
| **Localization** | Supports English and Turkish through ARB-based Flutter localization. |

## Architecture

The application uses a layered, provider-based structure that keeps UI, state, business logic, and data access separate.

```text
lib/
├── core/               # Theme, constants, utilities, extensions, DI, shared widgets
├── data/repositories/  # Firestore data-access layer
├── models/             # Shift, expense, user, goal, and analytics models
├── providers/          # Authentication, shift, and language state
├── services/           # Notifications, statistics sync, premium, and verification flows
├── screens/            # Application pages
├── widgets/            # Reusable components, dialogs, and charts
└── l10n/               # English and Turkish localization resources
```

## Technology

- Flutter and Dart
- Provider and get_it
- Firebase Authentication, Cloud Firestore, and Firebase Cloud Messaging
- flutter_local_notifications
- fl_chart
- Cloudinary for profile images
- ARB-based localization with `intl`

## Local Setup

### Prerequisites

- Flutter SDK compatible with Dart `^3.9.0`
- Android Studio or Xcode
- A Firebase project for local development

### Run the app

```bash
git clone https://github.com/numann44/Earn-Tab.git
cd Earn-Tab
flutter pub get
flutter gen-l10n
flutter run
```

### Firebase configuration

The repository is a public source snapshot. Production signing files and store credentials are not included. The checked-in development Firebase configuration exists for the public snapshot; forks should connect their own Firebase project before using the app with real data.

1. Create a Firebase project.
2. Enable Email/Password Authentication and Cloud Firestore.
3. Configure Firebase Cloud Messaging if notifications are required.
4. Run `flutterfire configure` for the platforms you use.
5. Deploy the included Firestore rules after reviewing the analytics-viewer role for your environment.

The store build uses the permanent package ID `com.earntab.app`. Do not change the package ID of an existing published application. Forks should use their own unique identifier and regenerate Firebase configuration.

### Android release signing

Release builds read signing values from `android/key.properties`. Keystores and signing properties are ignored by Git and must never be committed.

```properties
storePassword=your_store_password
keyPassword=your_key_password
keyAlias=your_key_alias
storeFile=/absolute/path/to/your/upload-keystore.jks
```

Without this file, the repository remains usable for development and tests but does not silently sign a release build with debug credentials.

## Quality Checks

```bash
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
```

The test suite covers earnings calculations, date-range statistics, formatting utilities, and input validation. GitHub Actions runs the same checks for pushes and pull requests.

## Data Access

Each user can read and write only their own profile, shifts, expenses, goals, and limits. Analytics documents can be listed only by accounts carrying the `analyticsViewer` or `admin` Firebase custom claim. Premium codes support direct validation but cannot be listed from a client.

## Ownership

The mobile and web software was designed and implemented by [Ahmet Numan Şahin](https://github.com/numann44). Product testing, marketing, and agency outreach were carried out with Ata Ayberk Köroğlu.

---

Built with Flutter for the Work and Travel community.
