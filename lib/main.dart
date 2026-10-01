import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

// Core imports
import 'core/di/injection.dart';
import 'core/theme/app_theme.dart';

// Localization
import 'l10n/app_localizations.dart';

// Firebase
import 'firebase_options.dart';

// Screens
import 'screens/auth_gate_screen.dart';

// Providers
import 'providers/auth_provider.dart';
import 'providers/shift_provider.dart';
import 'providers/language_provider.dart';

// Services
import 'services/push_notification_service.dart';
import 'services/email_verification_service.dart';
import 'services/notification/notification_manager.dart';
import 'services/premium_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Critical init only: Firebase + DI. Everything else is deferred so that
  // the UI can render even if a background service hangs or fails.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase.initializeApp error: $e');
  }

  try {
    await setupDependencies();
  } catch (e) {
    debugPrint('setupDependencies error: $e');
  }

  // Firestore settings are cheap and safe to call synchronously here.
  try {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  } catch (e) {
    debugPrint('Firestore settings error: $e');
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => AuthProvider()),
        ChangeNotifierProvider(create: (context) => ShiftProvider()),
        ChangeNotifierProvider(create: (context) => LanguageProvider()),
        ChangeNotifierProvider(create: (context) => PremiumService()),
      ],
      child: const EarnTabApp(),
    ),
  );

  // Defer non-critical services until after the first frame so that a hang
  // in any of them cannot prevent the UI from appearing.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    try {
      await NotificationManager().initialize();
    } catch (e) {
      debugPrint('NotificationManager.initialize error: $e');
    }

    try {
      await PushNotificationService().initialize();
    } catch (e) {
      debugPrint('PushNotificationService.initialize error: $e');
    }

    try {
      EmailVerificationService().initialize();
    } catch (e) {
      debugPrint('EmailVerificationService.initialize error: $e');
    }

    if (!kIsWeb) {
      try {
        FirebaseFirestore.instance.snapshotsInSync().listen((_) {});
      } catch (e) {
        debugPrint('snapshotsInSync error: $e');
      }
    }
  });
}

class EarnTabApp extends StatefulWidget {
  const EarnTabApp({super.key});

  @override
  State<EarnTabApp> createState() => _EarnTabAppState();
}

class _EarnTabAppState extends State<EarnTabApp> with WidgetsBindingObserver {
  final NotificationManager _notificationManager = NotificationManager();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (!mounted) return;

    switch (state) {
      case AppLifecycleState.resumed:
        // Uygulama foreground'a geldiğinde
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        authProvider.checkEmailVerificationOnResume();
        _notificationManager.onAppResumed();
        break;
      case AppLifecycleState.paused:
        // Uygulama arka plana geçtiğinde
        _notificationManager.onAppPaused();
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        return MaterialApp(
          title: 'EarnTab',
          locale: languageProvider.currentLocale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en', 'US'), Locale('tr', 'TR')],
          // Yeni AppTheme kullanımı
          theme: AppTheme.light,
          home: const AuthGateScreen(),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
