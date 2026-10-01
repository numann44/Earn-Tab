import 'package:get_it/get_it.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/repositories/repositories.dart';
import '../../services/notification/notification_manager.dart';

/// Global GetIt instance
final getIt = GetIt.instance;

/// Dependency Injection kurulumu
///
/// Bu fonksiyon uygulama başlangıcında çağrılmalıdır.
Future<void> setupDependencies() async {
  // ===== External Dependencies =====

  // Firebase instances (singleton)
  getIt.registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance);
  getIt.registerLazySingleton<FirebaseFirestore>(
    () => FirebaseFirestore.instance,
  );

  // ===== Repositories =====

  // Shift Repository
  getIt.registerLazySingleton<ShiftRepository>(
    () => ShiftRepository(
      firestore: getIt<FirebaseFirestore>(),
      auth: getIt<FirebaseAuth>(),
    ),
  );

  // Expense Repository
  getIt.registerLazySingleton<ExpenseRepository>(
    () => ExpenseRepository(
      firestore: getIt<FirebaseFirestore>(),
      auth: getIt<FirebaseAuth>(),
    ),
  );

  // Goal Repository
  getIt.registerLazySingleton<GoalRepository>(
    () => GoalRepository(
      firestore: getIt<FirebaseFirestore>(),
      auth: getIt<FirebaseAuth>(),
    ),
  );

  // Expense Limit Repository
  getIt.registerLazySingleton<ExpenseLimitRepository>(
    () => ExpenseLimitRepository(
      firestore: getIt<FirebaseFirestore>(),
      auth: getIt<FirebaseAuth>(),
    ),
  );

  // User Repository
  getIt.registerLazySingleton<UserRepository>(
    () => UserRepository(
      firestore: getIt<FirebaseFirestore>(),
      auth: getIt<FirebaseAuth>(),
    ),
  );

  // Earnings Stats Repository (Admin analytics için)
  getIt.registerLazySingleton<EarningsStatsRepository>(
    () => EarningsStatsRepository(
      firestore: getIt<FirebaseFirestore>(),
      auth: getIt<FirebaseAuth>(),
    ),
  );

  // ===== Services =====

  // Notification Manager (singleton)
  getIt.registerLazySingleton<NotificationManager>(() => NotificationManager());
}

/// Repository ve servisleri sıfırla (kullanıcı çıkışında)
Future<void> resetDependencies() async {
  // Singleton'ları sıfırlamak gerekirse
  // Kullanıcı çıkış yaptığında repository cache'leri temizlenebilir
}

/// Kolay erişim için getter'lar
class DI {
  DI._();

  static FirebaseAuth get auth => getIt<FirebaseAuth>();
  static FirebaseFirestore get firestore => getIt<FirebaseFirestore>();

  static ShiftRepository get shiftRepository => getIt<ShiftRepository>();
  static ExpenseRepository get expenseRepository => getIt<ExpenseRepository>();
  static GoalRepository get goalRepository => getIt<GoalRepository>();
  static ExpenseLimitRepository get expenseLimitRepository =>
      getIt<ExpenseLimitRepository>();
  static UserRepository get userRepository => getIt<UserRepository>();
  static EarningsStatsRepository get earningsStatsRepository =>
      getIt<EarningsStatsRepository>();

  static NotificationManager get notificationManager =>
      getIt<NotificationManager>();
}
