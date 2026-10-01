# Architecture

## Application boundaries

EarnTab is a Flutter mobile app with platform-specific background timer support. The UI is organized by responsibility rather than as independent feature packages.

```mermaid
flowchart TD
    Start[main.dart] --> Firebase[Firebase initialization and offline persistence]
    Start --> DI[get_it repository registration]
    Start --> Providers[Provider state]
    Providers --> Gate[Authentication and onboarding gate]
    Gate --> Screens[Product screens]
    Screens --> Facade[FirestoreService facade]
    Facade --> Repos[Domain repositories]
    Repos --> Store[Cloud Firestore]
    Screens --> Logic[Calculators and models]
    Providers --> Auth[Firebase Authentication]
    Screens --> Native[Notification and purchase services]
    Native --> Platforms[Android service / iOS ActivityKit / stores]
    Preview[preview.dart] --> Screens
    Preview --> Samples[In-memory sample streams]
```

`preview.dart` bypasses the production bootstrap. Optional goal and limit stream factories let the same screen widgets render with sample data. The gallery disables editing and purchase actions. It is deliberately separate from `main.dart` so a production build cannot accidentally select sample mode through an environment switch.

## Where to make a change

| Change | Start here |
| --- | --- |
| Application startup | `lib/main.dart`, `lib/core/di/injection.dart` |
| Authentication or profile | `lib/providers/auth_provider.dart`, `lib/screens/auth_gate_screen.dart` |
| First-run questions | `lib/screens/onboarding_screen.dart`, `lib/models/onboarding_data.dart` |
| Earnings calculation | `lib/models/shift.dart`, `lib/core/utils/statistics_calculator.dart` |
| Financial projections | `lib/core/utils/financial_analyzer.dart` |
| Database access | `lib/data/repositories/`, `lib/services/firestore_service.dart` |
| Shift timer and lifecycle | `lib/screens/main_screen.dart`, `lib/services/shift_timer_notification_service.dart` |
| Android ongoing notification | `android/app/src/main/kotlin/com/example/earn_tab/ShiftForegroundService.kt` |
| iOS Live Activity | `ios/LiveActivityManager.swift`, `ios/EarnTabWidgetAttributes.swift`, `ios/EarnTabWidgets/` |
| Store purchase state | `lib/services/premium_service.dart`, `lib/screens/premium_screen.dart` |
| UI strings | `lib/l10n/app_en.arb`, `lib/l10n/app_tr.arb` |

The Android Kotlin namespace still uses `com.example.earn_tab`; the published application ID is independently set to `com.earntab.app`. The iOS application identifier is `com.firstapp.earntab`. A namespace cleanup must account for native channel and manifest references and must not change published store identity.

## Firestore layout

```text
users/{uid}
  shifts/{shiftId}
  expenses/{expenseId}
  earningGoals/{goalId}
  expenseLimits/{limitId}
earnings_stats/{statId}
premium_codes/{codeHash}
```

- Private subcollections are scoped to the authenticated owner.
- Monthly analytics records are owner-written. Cross-user reads require an `admin` or `analyticsViewer` custom claim assigned by a trusted backend.
- Profile rules restrict client changes to premium-related fields.
- Promotional-code documents cannot be listed by clients. A known code hash can be read and its usage fields updated under the included rule constraints.

The checked-in rules combine the supplied mobile profile/code rules with the public repository's restricted analytics access. Publishing this repository does not deploy those rules to Firebase.

## Decisions and tradeoffs

**Completed versus planned work.** A planned shift contributes zero salary and earned income. Its planned time range is used for schedule presentation. That distinction is covered by a regression test.

**Offline persistence.** Firestore persistence is enabled during bootstrap. Local visibility does not imply that a write has reached the server; offline-to-online reconciliation still needs device testing.

**Startup responsiveness.** Core initialization precedes the UI, while notifications and verification listeners are deferred until after the first frame. Initialization failures are logged. A dedicated recoverable startup-error screen remains an improvement area.

**Repository layer with a compatibility facade.** The repository layer makes database operations easier to locate. Existing screens still use the singleton facade, and authentication, purchase management, and some UI calculations have broader responsibilities than ideal. The README describes this structure without claiming strict clean architecture.

**Financial assistant.** Its outputs use calculations and heuristics, not an external language model or trained forecasting model. Forecast quality depends on the amount and representativeness of the user's records.

**Purchases.** The client handles store events, product loading, restoration, and local premium state. A backend for receipt verification, entitlement reconciliation, refunds, and revocation is not included. Client purchase state should not be treated as authorization for a protected server resource.

**Promotional codes.** Usage increment and profile activation currently happen in separate writes. Atomic, server-managed redemption and abuse-resistant entitlement handling remain follow-up work.

**Web prototype.** The React example uses sample data and browser storage. There is no production data pipeline between that example and the Flutter app.
