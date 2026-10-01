/// Uygulama genelinde kullanılan sabit stringler
class AppStrings {
  AppStrings._();

  // App Info
  static const String appName = 'EarnTab';
  static const String appVersion = '1.0.0';
  // Set after first release (App Store Connect -> Apple ID)
  static const String appStoreId = '';

  // Firebase Collections
  static const String usersCollection = 'users';
  static const String shiftsCollection = 'shifts';
  static const String expensesCollection = 'expenses';
  static const String expenseLimitsCollection = 'expenseLimits';
  static const String earningGoalsCollection = 'earningGoals';
  static const String earningsStatsCollection =
      'earnings_stats'; // Ana seviye - admin analytics için

  // SharedPreferences Keys
  static const String keyShiftStartTime = 'shiftStartTime';
  static const String keyIsShiftActive = 'isShiftActive';
  static const String keyCurrentHourlyRate = 'currentHourlyRate';
  static const String keyEarnedAmount = 'earnedAmount';
  static const String keyShifts = 'shifts';
  static const String keyLanguage = 'language';
  static const String keyLastNotificationCheck = 'lastNotificationCheck';

  // Notification Channels
  static const String notificationChannelId = 'earn_tab_notifications';
  static const String notificationChannelName = 'EarnTab Notifications';
  static const String notificationChannelDesc =
      'Notifications for shift reminders and goals';

  // Expense Categories
  static const List<String> expenseCategories = [
    'Food',
    'Transport',
    'Market',
    'Fun',
    'Other',
  ];

  static const List<String> expenseCategoriesTr = [
    'Yemek',
    'Ulaşım',
    'Market',
    'Eğlence',
    'Diğer',
  ];

  // Period Types
  static const String periodDaily = 'daily';
  static const String periodWeekly = 'weekly';
  static const String periodMonthly = 'monthly';

  // Time Formats
  static const String timeFormat24 = 'HH:mm';
  static const String timeFormat12 = 'hh:mm a';
  static const String dateFormat = 'dd/MM/yyyy';
  static const String dateFormatLong = 'd MMMM yyyy';
  static const String dateTimeFormat = 'dd/MM/yyyy HH:mm';

  // Default Values
  static const String defaultStartTime = '09:00';
  static const String defaultEndTime = '17:00';
  static const double defaultHourlyRate = 0.0;

  // Currency
  static const String currencySymbol = '\$';
  static const String currencyCode = 'USD';

  // Error Messages
  static const String errorGeneric = 'An error occurred. Please try again.';
  static const String errorNetwork = 'Please check your internet connection.';
  static const String errorAuth = 'Authentication failed.';
  static const String errorNotFound = 'Data not found.';

  // Success Messages
  static const String successSaved = 'Saved successfully!';
  static const String successDeleted = 'Deleted successfully!';
  static const String successUpdated = 'Updated successfully!';
}
