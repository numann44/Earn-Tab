# 💰 EarnTab — Personal Earnings & Expense Tracker

A full-featured **Flutter** mobile application for tracking shifts, monitoring earnings, managing expenses, and gaining financial insights — all powered by **Firebase**.

> Built as a comprehensive personal finance companion for shift-based workers.

---

## ✨ Features

| Category | Details |
|---|---|
| **Shift Management** | Add, edit, delete shifts with date, time, hourly rate & tip tracking. View shifts in a calendar-style schedule. |
| **Earnings Dashboard** | Real-time earnings overview with daily, weekly, monthly, and yearly breakdowns. |
| **Statistics & Charts** | Interactive charts (fl_chart) showing income trends, comparisons, and earnings distribution. |
| **Expense Tracking** | Log expenses by category, set monthly spending limits, and track remaining budget. |
| **Financial Assistant** | AI-powered financial insights and smart suggestions based on your earning patterns. |
| **Goal Setting** | Set earning goals and track progress with visual indicators. |
| **USD Converter** | Live currency conversion to USD for international reference. |
| **Premium System** | Premium subscription with auto-expiration and pre-expiry warnings. |
| **Smart Notifications** | Daily reminders, goal achievement alerts, planned shift reminders, and premium expiry warnings. |
| **Multi-language** | Full localization support — English 🇺🇸 and Turkish 🇹🇷. |
| **Authentication** | Firebase Auth with email/password, email verification flow. |
| **Cloud Sync** | All data synced via Cloud Firestore with offline persistence. |

---

## 🏗️ Architecture

The project follows a **clean, layered architecture** inspired by MVVM:

```
lib/
├── core/               # App-wide utilities, theme, DI, extensions, constants
│   ├── di/             # Dependency injection setup (get_it)
│   ├── theme/          # App theme configuration
│   ├── constants/      # App-wide constants
│   ├── extensions/     # Dart extension methods
│   ├── utils/          # Helper utilities
│   └── widgets/        # Reusable core widgets
├── config/             # App configuration
├── data/
│   ├── repositories/   # Data access layer (Firestore CRUD)
│   └── constants/      # Data-layer constants
├── models/             # Data models (Shift, User, Expense, EarningGoal, etc.)
├── providers/          # State management (ChangeNotifier via Provider)
├── services/           # Business logic & background services
│   ├── notification/   # Notification manager & orchestration
│   └── ...             # Premium, sync, verification, reminders
├── screens/            # Full-page UI screens
├── widgets/            # Reusable UI components, dialogs, charts
├── l10n/               # Localization (ARB files for EN/TR)
└── main.dart           # App entry point
```

---

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| **Framework** | Flutter (Dart) |
| **State Management** | Provider |
| **Backend** | Firebase (Auth, Firestore, Storage, Messaging) |
| **Dependency Injection** | get_it |
| **Charts** | fl_chart |
| **Notifications** | flutter_local_notifications, Firebase Messaging |
| **Localization** | flutter_localizations + intl (ARB) |
| **HTTP** | http package |
| **Security** | crypto (secure hashing) |

---

## 📱 Screenshots

<!-- Add your app screenshots here -->
<!-- Example:
<p align="center">
  <img src="screenshots/home.png" width="250" />
  <img src="screenshots/statistics.png" width="250" />
  <img src="screenshots/expenses.png" width="250" />
</p>
-->

> 📸 *Screenshots coming soon — add images to a `screenshots/` folder and update this section.*

---

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.8.1+)
- [Firebase CLI](https://firebase.google.com/docs/cli)
- Android Studio / Xcode (for emulators)

### Installation

```bash
# Clone the repository
git clone https://github.com/numann44/Earn-Tab.git
cd Earn-Tab

# Install dependencies
flutter pub get

# Generate localization files
flutter gen-l10n

# Run the app
flutter run
```

### Firebase Setup

This project uses Firebase. To set up your own Firebase project:

1. Create a new project at [Firebase Console](https://console.firebase.google.com/)
2. Enable **Authentication** (Email/Password)
3. Enable **Cloud Firestore**
4. Enable **Cloud Storage**
5. Enable **Cloud Messaging**
6. Run `flutterfire configure` to generate your `firebase_options.dart`

---

## 📂 Key Screens

| Screen | Description |
|---|---|
| `HomeScreen` | Main dashboard with earnings summary and quick actions |
| `StatisticsScreen` | Detailed charts and earnings analytics |
| `ExpenseListPage` | Expense tracking with category management |
| `ShiftSchedulePage` | Calendar view of all shifts |
| `FinancialAssistantScreen` | AI-powered financial insights |
| `PremiumScreen` | Premium subscription management |
| `ProfileScreen` | User profile and settings |
| `UsdConverterScreen` | Currency conversion tool |

---

## 🤝 Contributing

This is a personal project developed for learning and internship purposes. Feel free to fork and use as reference!

---

## 📄 License

This project is for educational purposes.

---

<p align="center">
  Made with ❤️ using Flutter & Firebase
</p>
