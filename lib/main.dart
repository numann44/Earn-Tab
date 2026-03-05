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
import 'screens/login_screen.dart';
import 'screens/main_screen.dart';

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
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Setup Dependency Injection
  await setupDependencies();
  
  // Initialize Notification Manager (consolidated notification services)
  final notificationManager = NotificationManager();
  await notificationManager.initialize();
  
  // Initialize FCM/push notifications (legacy support)
  await PushNotificationService().initialize();
  
  // Initialize email verification service for iOS compatibility
  EmailVerificationService().initialize();
  
  // Enable offline persistence for Firestore
  if (kIsWeb) {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  } else {
    // Mobil için özel ayarlar
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    
    // Mobilde network durumunu kontrol et
    FirebaseFirestore.instance.snapshotsInSync().listen((_) {});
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
          supportedLocales: const [
            Locale('en', 'US'),
            Locale('tr', 'TR'),
          ],
          // Yeni AppTheme kullanımı
          theme: AppTheme.light,
          home: Consumer<AuthProvider>(
            builder: (context, authProvider, _) {
              if (authProvider.user != null) {
                return const MainScreen();
              }
              return const LoginScreen();
            },
          ),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
