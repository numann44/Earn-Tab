# Setup

## Toolchain

- Flutter **3.41.9**, including Dart **3.11.5**, is the CI baseline.
- Chrome is sufficient for the offline preview.
- Android Studio and an Android SDK are required for Android builds.
- macOS, Xcode, an iOS simulator, and CocoaPods are required for iOS builds.
- Node.js **22** and npm are used only by the optional React dashboard.

```sh
flutter pub get
flutter gen-l10n
flutter run -d chrome --target lib/preview.dart
```

The preview is read-only and uses fictional data. It does not require a Firebase project.

## Full mobile application

The checked-in Firebase files are client configuration, not service-account credentials. They identify the original app's project. Before running `lib/main.dart` against a backend, create and configure a Firebase project that you control.

1. Register your Android and iOS applications in Firebase.
2. Enable the sign-in providers you intend to test: email/password, Google, and Apple.
3. Create Cloud Firestore. Configure Storage and Cloud Messaging if you use those features.
4. Install the Firebase CLI and FlutterFire CLI, authenticate to your own project, and run `flutterfire configure --project YOUR_PROJECT_ID`.
5. Confirm `lib/firebase_options.dart`, `android/app/google-services.json`, and `ios/GoogleService-Info.plist` identify your project. The Xcode project references the plist at the `ios/` root.
6. Review `firestore.rules` and apply it only to the intended development project. Analytics access needs a trusted `admin` or `analyticsViewer` custom claim.
7. Configure Google OAuth client IDs in `lib/providers/auth_provider.dart`, Android certificate fingerprints, and iOS URL schemes in `ios/Runner/Info.plist`. Set up Sign in with Apple capabilities with your own development team.
8. Configure the Cloudinary unsigned-upload preset in `lib/config/cloudinary_config.dart` if testing profile-photo uploads. Restrict that preset to the file types and size limits you intend to allow.
9. Configure your own store products before testing the premium flow. Product identifiers live in `lib/services/premium_service.dart`.

```sh
flutter run --target lib/main.dart
```

Firebase configuration alone does not configure OAuth redirects, Apple capabilities, store products, or signing. Those must match your own registered applications.

## Android

The published package ID is `com.earntab.app`. Preserve it for updates to the existing listing. Forks should use a distinct application ID and regenerate their Firebase configuration.

Debug builds do not require release signing. Release builds read `android/key.properties`:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=YOUR_KEY_ALIAS
storeFile=/absolute/path/to/your/upload-keystore.jks
```

The properties file and keystores are ignored. Release builds do not silently fall back to a debug signing key.

```sh
flutter build apk --debug
```

Foreground-service and notification behavior should be exercised on a real device, including permission denial, app backgrounding, and process restart.

## iOS

```sh
flutter build ios --simulator --debug
open ios/Runner.xcworkspace
```

The app uses `com.firstapp.earntab`; the extension uses `com.firstapp.earntab.EarnTabWidgets`. Select your development team for device builds. The app targets iOS 13; the Live Activity extension targets iOS 16.2. Native ActivityKit calls are availability-guarded.

Xcode 27 rejects deployment targets below iOS 15, including older targets declared by CocoaPods dependencies. For a simulator-only compatibility check, keep the product's deployment settings intact and supply an override to Xcode after `pod install`:

```sh
cd ios
xcodebuild -workspace Runner.xcworkspace -scheme Runner \
  -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  IPHONEOS_DEPLOYMENT_TARGET=16.2 CODE_SIGNING_ALLOWED=NO build
```

This command builds a simulator binary with a minimum target of 16.2; it does not validate iOS 13 compatibility or change the release configuration. Use a compatible Xcode/SDK when validating the app's declared minimum version.

Use the `.xcworkspace`, not the `.xcodeproj`, after CocoaPods installation. Real Apple sign-in, purchases, and notification delivery require the corresponding platform configuration and device/sandbox testing.

## Other platform folders

The repository retains Flutter's web, macOS, Linux, and Windows scaffolding. Their presence is not a claim that the full product is supported or tested on those platforms. The web build verified in CI is the offline gallery, not the full authenticated mobile experience.
