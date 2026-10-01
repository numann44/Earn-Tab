import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// The name of the application
  ///
  /// In en, this message translates to:
  /// **'EarnTab'**
  String get appTitle;

  /// Bottom navigation home tab
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// Bottom navigation expenses tab
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

  /// Shifts section title
  ///
  /// In en, this message translates to:
  /// **'Shifts'**
  String get shifts;

  /// Bottom navigation statistics tab
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statistics;

  /// More page title
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// Net earnings label
  ///
  /// In en, this message translates to:
  /// **'Net Earnings'**
  String get netEarnings;

  /// Income label
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// Salary label
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get salary;

  /// Tips label
  ///
  /// In en, this message translates to:
  /// **'Tips'**
  String get tips;

  /// Daily period filter
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// Weekly period filter
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// Monthly period filter
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// All time period filter
  ///
  /// In en, this message translates to:
  /// **'All Time'**
  String get allTime;

  /// Active shift status
  ///
  /// In en, this message translates to:
  /// **'Shift Active'**
  String get shiftActive;

  /// Live earnings label
  ///
  /// In en, this message translates to:
  /// **'Live Earnings'**
  String get liveEarnings;

  /// Hourly wage input label
  ///
  /// In en, this message translates to:
  /// **'Hourly Wage (\$)'**
  String get hourlyWage;

  /// Stop shift button
  ///
  /// In en, this message translates to:
  /// **'Stop Shift'**
  String get stopShift;

  /// Start shift button text
  ///
  /// In en, this message translates to:
  /// **'Start Shift'**
  String get startToShift;

  /// Manual shift adding button text
  ///
  /// In en, this message translates to:
  /// **'Add Shift Manually'**
  String get manualShiftAdding;

  /// Earning goal title
  ///
  /// In en, this message translates to:
  /// **'Earning Goal'**
  String get earningGoal;

  /// Current amount label
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get current;

  /// Target amount label
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get target;

  /// Remaining amount label
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remaining;

  /// Target date label
  ///
  /// In en, this message translates to:
  /// **'Target Date'**
  String get targetDate;

  /// Days left label
  ///
  /// In en, this message translates to:
  /// **'Days Left'**
  String get daysLeft;

  /// Overdue status
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// Goal achieved message
  ///
  /// In en, this message translates to:
  /// **'Goal Achieved!'**
  String get goalAchieved;

  /// Set earning goal prompt
  ///
  /// In en, this message translates to:
  /// **'Set your earning goal'**
  String get setYourEarningGoal;

  /// Track progress description
  ///
  /// In en, this message translates to:
  /// **'Track your progress and stay motivated'**
  String get trackYourProgress;

  /// Sign in button text
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// Create account button text
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// Login screen welcome message
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get welcomeBack;

  /// Login screen subtitle
  ///
  /// In en, this message translates to:
  /// **'Sign in to your EarnTab account'**
  String get signInToYourAccount;

  /// Email input field label
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailAddress;

  /// Password input field label
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// Email validation error
  ///
  /// In en, this message translates to:
  /// **'Please enter your email'**
  String get pleaseEnterYourEmail;

  /// Email format validation error
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get pleaseEnterValidEmail;

  /// Password validation error
  ///
  /// In en, this message translates to:
  /// **'Please enter your password'**
  String get pleaseEnterYourPassword;

  /// Password length validation error
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get passwordMinLength;

  /// Sign up prompt text
  ///
  /// In en, this message translates to:
  /// **'New to EarnTab?'**
  String get newToEarnTab;

  /// Signup screen subtitle
  ///
  /// In en, this message translates to:
  /// **'Join EarnTab to start tracking your earnings'**
  String get joinEarnTabToStart;

  /// Username label
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// Username validation error
  ///
  /// In en, this message translates to:
  /// **'Please enter a username'**
  String get pleaseEnterUsername;

  /// Username length validation error
  ///
  /// In en, this message translates to:
  /// **'Username must be at least 3 characters'**
  String get usernameMinLength;

  /// Link to login from signup
  ///
  /// In en, this message translates to:
  /// **'Sign In Instead'**
  String get signInInstead;

  /// Login prompt from signup
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// Success dialog title
  ///
  /// In en, this message translates to:
  /// **'Account Created!'**
  String get accountCreated;

  /// Verification email sent message
  ///
  /// In en, this message translates to:
  /// **'Verification email sent! Check your inbox.'**
  String get verificationEmailSent;

  /// Acknowledgment button
  ///
  /// In en, this message translates to:
  /// **'Got It'**
  String get gotIt;

  /// Generic account creation error
  ///
  /// In en, this message translates to:
  /// **'An error occurred while creating your account'**
  String get errorCreatingAccount;

  /// Start shift button
  ///
  /// In en, this message translates to:
  /// **'Start Shift'**
  String get startShift;

  /// Hourly rate dialog title
  ///
  /// In en, this message translates to:
  /// **'Enter Hourly Rate'**
  String get enterHourlyRate;

  /// Hourly rate input label
  ///
  /// In en, this message translates to:
  /// **'Hourly Rate (\$)'**
  String get hourlyRate;

  /// Cancel button
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Save button
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Save shift dialog title
  ///
  /// In en, this message translates to:
  /// **'Save Shift'**
  String get saveShift;

  /// Working hours label
  ///
  /// In en, this message translates to:
  /// **'Working Hours'**
  String get workingHours;

  /// Tips input label
  ///
  /// In en, this message translates to:
  /// **'Tips (Optional)'**
  String get tipsOptional;

  /// Estimated earnings label
  ///
  /// In en, this message translates to:
  /// **'Estimated Earnings'**
  String get estimatedEarnings;

  /// Add shift dialog title
  ///
  /// In en, this message translates to:
  /// **'Add Shift'**
  String get addShift;

  /// Shift date label
  ///
  /// In en, this message translates to:
  /// **'Shift Date'**
  String get shiftDate;

  /// Edit shift dialog title
  ///
  /// In en, this message translates to:
  /// **'Edit Shift'**
  String get editShift;

  /// Delete shift confirmation title
  ///
  /// In en, this message translates to:
  /// **'Delete Shift'**
  String get deleteShift;

  /// Delete shift confirmation message
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this shift? This action cannot be undone.'**
  String get deleteShiftConfirm;

  /// Delete button
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Save changes button
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// Total earnings label
  ///
  /// In en, this message translates to:
  /// **'Total Earnings'**
  String get totalEarnings;

  /// Total hours label
  ///
  /// In en, this message translates to:
  /// **'Total Hours'**
  String get totalHours;

  /// Enter hourly rate dialog title
  ///
  /// In en, this message translates to:
  /// **'Enter Hourly Rate'**
  String get enterHourlyRateDialog;

  /// Start shift button in dialog
  ///
  /// In en, this message translates to:
  /// **'Start Shift'**
  String get startShiftButton;

  /// Set earning goal dialog title
  ///
  /// In en, this message translates to:
  /// **'Set Earning Goal'**
  String get setEarningGoal;

  /// Edit earning goal dialog title
  ///
  /// In en, this message translates to:
  /// **'Edit Earning Goal'**
  String get editEarningGoal;

  /// Target amount input label
  ///
  /// In en, this message translates to:
  /// **'Target Amount (\$)'**
  String get targetAmount;

  /// Target date input label with required indicator
  ///
  /// In en, this message translates to:
  /// **'Target Date *'**
  String get targetDateRequired;

  /// Target date placeholder text
  ///
  /// In en, this message translates to:
  /// **'Select target date *'**
  String get selectTargetDate;

  /// Earning goal info description
  ///
  /// In en, this message translates to:
  /// **'Track your progress and stay motivated to reach your earning target.'**
  String get earningGoalDescription;

  /// Set goal button text
  ///
  /// In en, this message translates to:
  /// **'Set Goal'**
  String get setGoal;

  /// Update goal button text
  ///
  /// In en, this message translates to:
  /// **'Update Goal'**
  String get updateGoal;

  /// Delete goal button text
  ///
  /// In en, this message translates to:
  /// **'Delete Goal'**
  String get deleteGoal;

  /// Delete goal confirmation message
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this earning goal?'**
  String get deleteGoalConfirm;

  /// Hourly rate per hour label
  ///
  /// In en, this message translates to:
  /// **'Hourly Rate (\$/hour)'**
  String get hourlyRatePerHour;

  /// Hours input placeholder
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get hoursPlaceholder;

  /// Dollar amount placeholder
  ///
  /// In en, this message translates to:
  /// **'\$'**
  String get dollarPlaceholder;

  /// Monday weekday
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get monday;

  /// Tuesday weekday
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get tuesday;

  /// Wednesday weekday
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get wednesday;

  /// Thursday weekday
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get thursday;

  /// Friday weekday
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get friday;

  /// Saturday weekday
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get saturday;

  /// Sunday weekday
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get sunday;

  /// January month
  ///
  /// In en, this message translates to:
  /// **'January'**
  String get january;

  /// February month
  ///
  /// In en, this message translates to:
  /// **'February'**
  String get february;

  /// March month
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get march;

  /// April month
  ///
  /// In en, this message translates to:
  /// **'April'**
  String get april;

  /// May month
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get may;

  /// June month
  ///
  /// In en, this message translates to:
  /// **'June'**
  String get june;

  /// July month
  ///
  /// In en, this message translates to:
  /// **'July'**
  String get july;

  /// August month
  ///
  /// In en, this message translates to:
  /// **'August'**
  String get august;

  /// September month
  ///
  /// In en, this message translates to:
  /// **'September'**
  String get september;

  /// October month
  ///
  /// In en, this message translates to:
  /// **'October'**
  String get october;

  /// November month
  ///
  /// In en, this message translates to:
  /// **'November'**
  String get november;

  /// December month
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get december;

  /// Shift schedule title
  ///
  /// In en, this message translates to:
  /// **'Shift Schedule'**
  String get shiftSchedule;

  /// Last week button
  ///
  /// In en, this message translates to:
  /// **'Last Week'**
  String get lastWeek;

  /// This week button
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get thisWeek;

  /// Next week button
  ///
  /// In en, this message translates to:
  /// **'Next Week'**
  String get nextWeek;

  /// Add planned shift button
  ///
  /// In en, this message translates to:
  /// **'Add Planned Shift'**
  String get addPlannedShift;

  /// Hours label
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get hours;

  /// Single shift label
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get shift;

  /// Multiple shifts label
  ///
  /// In en, this message translates to:
  /// **'{count} Shifts'**
  String shiftsCount(int count);

  /// No shifts label
  ///
  /// In en, this message translates to:
  /// **'No shifts'**
  String get noShifts;

  /// Day off label
  ///
  /// In en, this message translates to:
  /// **'OFF'**
  String get off;

  /// Average per day label
  ///
  /// In en, this message translates to:
  /// **'Average/Day'**
  String get averagePerDay;

  /// Expense limit title
  ///
  /// In en, this message translates to:
  /// **'Expense Limit'**
  String get expenseLimit;

  /// Limit amount label
  ///
  /// In en, this message translates to:
  /// **'Limit Amount:'**
  String get limitAmount;

  /// Period label
  ///
  /// In en, this message translates to:
  /// **'Period:'**
  String get period;

  /// Created date label
  ///
  /// In en, this message translates to:
  /// **'Created:'**
  String get created;

  /// Edit button label
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// Delete expense limit title
  ///
  /// In en, this message translates to:
  /// **'Delete Expense Limit'**
  String get deleteExpenseLimit;

  /// Delete expense limit confirmation
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this expense limit?'**
  String get deleteExpenseLimitConfirm;

  /// Cannot undo warning
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get thisActionCannotBeUndone;

  /// Expense summary title
  ///
  /// In en, this message translates to:
  /// **'Expense Summary'**
  String get expenseSummary;

  /// This month label
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get thisMonth;

  /// Daily average label
  ///
  /// In en, this message translates to:
  /// **'Daily Avg'**
  String get dailyAvg;

  /// Set limit button
  ///
  /// In en, this message translates to:
  /// **'Set Limit'**
  String get setLimit;

  /// Total expenses label
  ///
  /// In en, this message translates to:
  /// **'Total Expenses'**
  String get totalExpenses;

  /// Expense limits section title
  ///
  /// In en, this message translates to:
  /// **'Expense Limits'**
  String get expenseLimits;

  /// Your expenses section title
  ///
  /// In en, this message translates to:
  /// **'Your Expenses'**
  String get yourExpenses;

  /// Transactions count label
  ///
  /// In en, this message translates to:
  /// **'transactions'**
  String get transactions;

  /// Planned status
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get planned;

  /// Track expenses title
  ///
  /// In en, this message translates to:
  /// **'Track Your Expenses'**
  String get trackExpenses;

  /// Add expenses instruction
  ///
  /// In en, this message translates to:
  /// **'Add expenses easily and categorize them.\nClick the + button to start!'**
  String get addExpensesEasily;

  /// Food category
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get food;

  /// Transport category
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get transport;

  /// Market category
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get market;

  /// Fun category
  ///
  /// In en, this message translates to:
  /// **'Fun'**
  String get fun;

  /// Add expense title
  ///
  /// In en, this message translates to:
  /// **'Add Expense'**
  String get addExpense;

  /// Expense title field
  ///
  /// In en, this message translates to:
  /// **'Expense Title'**
  String get expenseTitle;

  /// Expense amount field
  ///
  /// In en, this message translates to:
  /// **'Expense Amount'**
  String get expenseAmount;

  /// Date field
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// Category field
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// Add button
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// Edit expense title
  ///
  /// In en, this message translates to:
  /// **'Edit Expense'**
  String get editExpense;

  /// Delete expense title
  ///
  /// In en, this message translates to:
  /// **'Delete Expense'**
  String get deleteExpense;

  /// Delete expense confirmation
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this expense? This action cannot be undone.'**
  String get deleteExpenseConfirm;

  /// No limit set message
  ///
  /// In en, this message translates to:
  /// **'No expense limit set yet. Click \'Set Limit\' button to add a limit.'**
  String get noLimitSet;

  /// Limit exceeded label
  ///
  /// In en, this message translates to:
  /// **'Limit exceeded'**
  String get limitExceeded;

  /// Used percentage label
  ///
  /// In en, this message translates to:
  /// **'used'**
  String get used;

  /// Expense limit warning title
  ///
  /// In en, this message translates to:
  /// **'Expense limit warning'**
  String get expenseLimitWarning;

  /// Message shown when no expenses for selected week
  ///
  /// In en, this message translates to:
  /// **'No expenses for this week. Click the + button to add an expense!'**
  String get noExpensesForWeek;

  /// Logout button
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// Account settings section title
  ///
  /// In en, this message translates to:
  /// **'Account Settings'**
  String get accountSettings;

  /// Change email item title
  ///
  /// In en, this message translates to:
  /// **'Change Email'**
  String get changeEmail;

  /// Change email subtitle
  ///
  /// In en, this message translates to:
  /// **'Update your email address'**
  String get updateYourEmail;

  /// Change password item title
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePassword;

  /// Change password subtitle
  ///
  /// In en, this message translates to:
  /// **'Update your password'**
  String get updateYourPassword;

  /// Personal info section title
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get personalInformation;

  /// Username required validation
  ///
  /// In en, this message translates to:
  /// **'Username is required'**
  String get usernameRequired;

  /// State label
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get state;

  /// City label
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// Company label
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get company;

  /// Jobs section title
  ///
  /// In en, this message translates to:
  /// **'My Jobs'**
  String get myJobs;

  /// Max jobs tooltip
  ///
  /// In en, this message translates to:
  /// **'Maximum 5 jobs allowed'**
  String get maxJobsAllowed;

  /// Label for the job picker dropdown on shift dialogs
  ///
  /// In en, this message translates to:
  /// **'Job (optional)'**
  String get selectJobOptional;

  /// Job picker dropdown option for a manually entered hourly rate
  ///
  /// In en, this message translates to:
  /// **'Custom rate'**
  String get customRate;

  /// Jobs suffix for count
  ///
  /// In en, this message translates to:
  /// **'jobs'**
  String get jobsSuffix;

  /// Per hour suffix
  ///
  /// In en, this message translates to:
  /// **'hour'**
  String get perHour;

  /// Add job dialog title
  ///
  /// In en, this message translates to:
  /// **'Add New Job'**
  String get addNewJob;

  /// Edit job dialog title
  ///
  /// In en, this message translates to:
  /// **'Edit Job'**
  String get editJob;

  /// Job title label
  ///
  /// In en, this message translates to:
  /// **'Job Title'**
  String get jobTitle;

  /// Hourly rate label with currency
  ///
  /// In en, this message translates to:
  /// **'Hourly Rate (\$)'**
  String get hourlyRateCurrency;

  /// Delete job title
  ///
  /// In en, this message translates to:
  /// **'Delete Job'**
  String get deleteJob;

  /// Delete job confirmation
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this job?'**
  String get deleteJobConfirm;

  /// Email not verified title
  ///
  /// In en, this message translates to:
  /// **'Email not verified'**
  String get emailNotVerified;

  /// Email verify subtitle
  ///
  /// In en, this message translates to:
  /// **'Please verify your email address'**
  String get pleaseVerifyEmail;

  /// Check status button
  ///
  /// In en, this message translates to:
  /// **'Check Status'**
  String get checkStatus;

  /// Resend email button
  ///
  /// In en, this message translates to:
  /// **'Resend Email'**
  String get resendEmail;

  /// New email label
  ///
  /// In en, this message translates to:
  /// **'New Email'**
  String get newEmail;

  /// Current password label
  ///
  /// In en, this message translates to:
  /// **'Current Password'**
  String get currentPassword;

  /// New password label
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPassword;

  /// Confirm new password label
  ///
  /// In en, this message translates to:
  /// **'Confirm New Password'**
  String get confirmNewPassword;

  /// Please fill all fields validation
  ///
  /// In en, this message translates to:
  /// **'Please fill in all fields'**
  String get pleaseFillAllFields;

  /// Passwords do not match validation
  ///
  /// In en, this message translates to:
  /// **'New passwords do not match'**
  String get passwordsDoNotMatch;

  /// Email updated success message
  ///
  /// In en, this message translates to:
  /// **'Email updated. Please verify your new email.'**
  String get emailUpdated;

  /// Password updated success message
  ///
  /// In en, this message translates to:
  /// **'Password updated successfully'**
  String get passwordUpdated;

  /// Email verified success
  ///
  /// In en, this message translates to:
  /// **'Email verified successfully!'**
  String get emailVerified;

  /// Email not verified yet message
  ///
  /// In en, this message translates to:
  /// **'Email not verified yet. Please check your email and click the verification link.'**
  String get emailNotVerifiedYet;

  /// Profile photo updated message
  ///
  /// In en, this message translates to:
  /// **'Profile photo updated successfully!'**
  String get profilePhotoUpdated;

  /// Failed to update profile message
  ///
  /// In en, this message translates to:
  /// **'Failed to update profile'**
  String get failedToUpdateProfile;

  /// Failed upload photo message
  ///
  /// In en, this message translates to:
  /// **'Failed to upload photo'**
  String get failedToUploadPhoto;

  /// Configure cloudinary instruction
  ///
  /// In en, this message translates to:
  /// **'Please configure Cloudinary in lib/config/cloudinary_config.dart'**
  String get configureCloudinary;

  /// Upload error prefix
  ///
  /// In en, this message translates to:
  /// **'Upload error'**
  String get uploadError;

  /// Error selecting image prefix
  ///
  /// In en, this message translates to:
  /// **'Error selecting image'**
  String get errorSelectingImage;

  /// Profile updated message
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// Update failed message
  ///
  /// In en, this message translates to:
  /// **'Update failed'**
  String get updateFailed;

  /// Enter job title validation
  ///
  /// In en, this message translates to:
  /// **'Please enter a job title'**
  String get pleaseEnterJobTitle;

  /// Expense limit warning message
  ///
  /// In en, this message translates to:
  /// **'This expense will exceed the limit you set for {category} category. Do you want to continue?'**
  String expenseLimitWarningMessage(String category);

  /// Continue button
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// Make changes button text
  ///
  /// In en, this message translates to:
  /// **'Make Changes'**
  String get makeChanges;

  /// Active status
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// Confirmed status
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get confirmed;

  /// Future status
  ///
  /// In en, this message translates to:
  /// **'Future'**
  String get future;

  /// Today status
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// Past status
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get past;

  /// Estimated time range label
  ///
  /// In en, this message translates to:
  /// **'Estimated Time Range'**
  String get estimatedTimeRange;

  /// Start time label
  ///
  /// In en, this message translates to:
  /// **'Start Time'**
  String get startTime;

  /// End time label
  ///
  /// In en, this message translates to:
  /// **'End Time'**
  String get endTime;

  /// Planned shift label
  ///
  /// In en, this message translates to:
  /// **'Planned Shift'**
  String get plannedShift;

  /// Planned shift information message
  ///
  /// In en, this message translates to:
  /// **'You can edit this shift later to add exact hours, tips, and earnings after working.'**
  String get plannedShiftInfo;

  /// Edit to add details prompt
  ///
  /// In en, this message translates to:
  /// **'Edit to add exact hours and earnings'**
  String get editToAddDetails;

  /// Tap to edit shift prompt
  ///
  /// In en, this message translates to:
  /// **'Tap to edit this shift'**
  String get tapToEditShift;

  /// Shift calendar title
  ///
  /// In en, this message translates to:
  /// **'Shift Calendar'**
  String get shiftCalendar;

  /// More screen extra tools section title
  ///
  /// In en, this message translates to:
  /// **'Extra Tools'**
  String get extraTools;

  /// USD converter title
  ///
  /// In en, this message translates to:
  /// **'USD Converter'**
  String get usdConverter;

  /// USD converter subtitle
  ///
  /// In en, this message translates to:
  /// **'Convert your earnings to your local currency'**
  String get usdConverterSubtitle;

  /// About app section title
  ///
  /// In en, this message translates to:
  /// **'About App'**
  String get aboutApp;

  /// Help and support title
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get helpSupport;

  /// Help and support subtitle
  ///
  /// In en, this message translates to:
  /// **'Get help and contact support'**
  String get helpSupportSubtitle;

  /// Rate app title
  ///
  /// In en, this message translates to:
  /// **'Rate App'**
  String get rateApp;

  /// Rate app subtitle
  ///
  /// In en, this message translates to:
  /// **'Rate EarnTab in the App Store'**
  String get rateAppSubtitle;

  /// About title
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// About subtitle
  ///
  /// In en, this message translates to:
  /// **'Version and app information'**
  String get aboutSubtitle;

  /// Notifications title
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// Notifications enabled text
  ///
  /// In en, this message translates to:
  /// **'Notifications are enabled'**
  String get notificationsEnabled;

  /// Notifications enabled success message
  ///
  /// In en, this message translates to:
  /// **'Notifications enabled successfully!'**
  String get notificationsEnabledSuccess;

  /// Tap to enable notifications text
  ///
  /// In en, this message translates to:
  /// **'Tap to enable notifications'**
  String get tapToEnableNotifications;

  /// Enabled status label
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get enabled;

  /// Notification permission denied message
  ///
  /// In en, this message translates to:
  /// **'Notification permission denied. You can enable it in device settings.'**
  String get notificationPermissionDenied;

  /// You will receive header
  ///
  /// In en, this message translates to:
  /// **'You will receive:'**
  String get youWillReceive;

  /// Daily shift reminders item
  ///
  /// In en, this message translates to:
  /// **'Daily shift reminders'**
  String get dailyShiftReminders;

  /// Goal progress updates item
  ///
  /// In en, this message translates to:
  /// **'Goal progress updates'**
  String get goalProgressUpdates;

  /// Planned shift notifications item
  ///
  /// In en, this message translates to:
  /// **'Planned shift notifications'**
  String get plannedShiftNotifications;

  /// Rest day messages item
  ///
  /// In en, this message translates to:
  /// **'Rest day messages'**
  String get restDayMessages;

  /// Close button
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// Clear all data button
  ///
  /// In en, this message translates to:
  /// **'Clear All Data'**
  String get clearAllData;

  /// Clear data warning
  ///
  /// In en, this message translates to:
  /// **'This will permanently delete all your shifts, expenses, and goals. This action cannot be undone.\n\nAre you sure you want to continue?'**
  String get clearAllDataWarning;

  /// Clear data coming soon message
  ///
  /// In en, this message translates to:
  /// **'Clear data functionality will be implemented soon'**
  String get clearDataComingSoon;

  /// Version label with placeholder
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String version(String version);

  /// About description
  ///
  /// In en, this message translates to:
  /// **'Track your shifts, manage expenses, and monitor your earnings with ease.'**
  String get aboutDescription;

  /// Copyright text
  ///
  /// In en, this message translates to:
  /// **'© 2024 EarnTab. All rights reserved.'**
  String get copyright;

  /// Amount to convert label
  ///
  /// In en, this message translates to:
  /// **'Amount to Convert'**
  String get amountToConvert;

  /// Max button label
  ///
  /// In en, this message translates to:
  /// **'MAX'**
  String get max;

  /// Converted amount label
  ///
  /// In en, this message translates to:
  /// **'Converted Amount'**
  String get convertedAmount;

  /// Cached rate label
  ///
  /// In en, this message translates to:
  /// **'Cached Rate'**
  String get cachedRate;

  /// Current rate label
  ///
  /// In en, this message translates to:
  /// **'Current Rate'**
  String get currentRate;

  /// Last updated label
  ///
  /// In en, this message translates to:
  /// **'Last updated: {time}'**
  String lastUpdated(String time);

  /// Current amount label
  ///
  /// In en, this message translates to:
  /// **'Current Amount'**
  String get currentAmount;

  /// All-time net earnings hint
  ///
  /// In en, this message translates to:
  /// **'All-time net earnings • Tap to use'**
  String get allTimeNetEarningsTapToUse;

  /// Updating rate text
  ///
  /// In en, this message translates to:
  /// **'Updating Rate...'**
  String get updatingRate;

  /// Update exchange rate button
  ///
  /// In en, this message translates to:
  /// **'Update Exchange Rate'**
  String get updateExchangeRate;

  /// Using cached rate message
  ///
  /// In en, this message translates to:
  /// **'Could not fetch current rate. Using last cached rate.'**
  String get usingCachedRate;

  /// Using default rate message
  ///
  /// In en, this message translates to:
  /// **'Could not fetch exchange rate. Using default rate.'**
  String get usingDefaultRate;

  /// Financial assistant title
  ///
  /// In en, this message translates to:
  /// **'Financial Assistant'**
  String get financialAssistant;

  /// Financial assistant subtitle
  ///
  /// In en, this message translates to:
  /// **'Get AI-powered insights about your finances'**
  String get financialAssistantSubtitle;

  /// Financial assistant description
  ///
  /// In en, this message translates to:
  /// **'Tap on a question below to get personalized insights based on your shift and expense data.'**
  String get financialAssistantDescription;

  /// Financial assistant info text
  ///
  /// In en, this message translates to:
  /// **'Predictions are based on all your historical data patterns for more accurate results.'**
  String get financialAssistantInfo;

  /// Monthly savings prediction title
  ///
  /// In en, this message translates to:
  /// **'Monthly Savings Prediction'**
  String get monthlySavingsPrediction;

  /// Monthly savings question
  ///
  /// In en, this message translates to:
  /// **'If I continue at this pace, how much will I save by end of month?'**
  String get monthlySavingsQuestion;

  /// Expense prediction title
  ///
  /// In en, this message translates to:
  /// **'Expense Prediction'**
  String get expensePrediction;

  /// Expense prediction question
  ///
  /// In en, this message translates to:
  /// **'At my current spending rate, how much will I spend by end of month?'**
  String get expenseQuestion;

  /// Income prediction title
  ///
  /// In en, this message translates to:
  /// **'Income Prediction'**
  String get incomePrediction;

  /// Income prediction question
  ///
  /// In en, this message translates to:
  /// **'At this shift tempo, how much will I earn by end of month?'**
  String get incomeQuestion;

  /// Trend analysis title
  ///
  /// In en, this message translates to:
  /// **'Trend Analysis'**
  String get trendAnalysis;

  /// Trend analysis question
  ///
  /// In en, this message translates to:
  /// **'Are my earnings and expenses increasing or decreasing?'**
  String get trendQuestion;

  /// Positive savings prediction message
  ///
  /// In en, this message translates to:
  /// **'You are on track to save money this month!'**
  String get savingsPredictionPositive;

  /// Negative savings prediction message
  ///
  /// In en, this message translates to:
  /// **'Your expenses may exceed your income this month.'**
  String get savingsPredictionNegative;

  /// Expense prediction description
  ///
  /// In en, this message translates to:
  /// **'Based on your daily spending patterns'**
  String get expensePredictionDescription;

  /// Income prediction description
  ///
  /// In en, this message translates to:
  /// **'Based on your shift tempo this month'**
  String get incomePredictionDescription;

  /// Predicted income label
  ///
  /// In en, this message translates to:
  /// **'Predicted Income'**
  String get predictedIncome;

  /// Predicted expenses label
  ///
  /// In en, this message translates to:
  /// **'Predicted Expenses'**
  String get predictedExpenses;

  /// Daily average income label
  ///
  /// In en, this message translates to:
  /// **'Daily Avg. Income'**
  String get dailyAverageIncome;

  /// Daily average expense label
  ///
  /// In en, this message translates to:
  /// **'Daily Avg. Expense'**
  String get dailyAverageExpense;

  /// Days remaining label
  ///
  /// In en, this message translates to:
  /// **'Days Remaining'**
  String get daysRemaining;

  /// Current expenses label
  ///
  /// In en, this message translates to:
  /// **'Current Expenses'**
  String get currentExpensesLabel;

  /// Additional projected label
  ///
  /// In en, this message translates to:
  /// **'Additional Projected'**
  String get additionalProjected;

  /// Current income label
  ///
  /// In en, this message translates to:
  /// **'Current Income'**
  String get currentIncomeLabel;

  /// Average per shift label
  ///
  /// In en, this message translates to:
  /// **'Average Per Shift'**
  String get averagePerShift;

  /// Shifts completed label
  ///
  /// In en, this message translates to:
  /// **'Shifts Completed'**
  String get shiftsCompleted;

  /// Income trend label
  ///
  /// In en, this message translates to:
  /// **'Income Trend'**
  String get incomeTrend;

  /// Expense trend label
  ///
  /// In en, this message translates to:
  /// **'Expense Trend'**
  String get expenseTrend;

  /// Increasing direction
  ///
  /// In en, this message translates to:
  /// **'Increasing'**
  String get increasing;

  /// Decreasing direction
  ///
  /// In en, this message translates to:
  /// **'Decreasing'**
  String get decreasing;

  /// Stable direction
  ///
  /// In en, this message translates to:
  /// **'Stable'**
  String get stable;

  /// Best trend summary
  ///
  /// In en, this message translates to:
  /// **'Great job! Your income is up and expenses are down.'**
  String get trendSummaryBest;

  /// Good trend summary
  ///
  /// In en, this message translates to:
  /// **'Your income is growing while expenses remain stable.'**
  String get trendSummaryGood;

  /// Both up trend summary
  ///
  /// In en, this message translates to:
  /// **'Both income and expenses are increasing.'**
  String get trendSummaryBothUp;

  /// Expense down trend summary
  ///
  /// In en, this message translates to:
  /// **'You\'re spending less with stable income.'**
  String get trendSummaryExpenseDown;

  /// Stable trend summary
  ///
  /// In en, this message translates to:
  /// **'Your finances are stable this period.'**
  String get trendSummaryStable;

  /// Expense up trend summary
  ///
  /// In en, this message translates to:
  /// **'Watch out! Expenses are rising with stable income.'**
  String get trendSummaryExpenseUp;

  /// Both down trend summary
  ///
  /// In en, this message translates to:
  /// **'Both income and expenses are decreasing.'**
  String get trendSummaryBothDown;

  /// Income down trend summary
  ///
  /// In en, this message translates to:
  /// **'Caution: Income is dropping with stable expenses.'**
  String get trendSummaryIncomeDown;

  /// Worst trend summary
  ///
  /// In en, this message translates to:
  /// **'Warning: Income is down while expenses are up.'**
  String get trendSummaryWorst;

  /// Average shifts per week label
  ///
  /// In en, this message translates to:
  /// **'Shifts Per Week (Avg)'**
  String get shiftsPerWeek;

  /// Weekly average expense label
  ///
  /// In en, this message translates to:
  /// **'Weekly Avg. Expense'**
  String get weeklyAverageExpense;

  /// Total historical expense label
  ///
  /// In en, this message translates to:
  /// **'Total Historical Expense'**
  String get totalHistoricalExpense;

  /// Historical data days label
  ///
  /// In en, this message translates to:
  /// **'Days of Data'**
  String get historicalDataDays;

  /// Total historical shifts label
  ///
  /// In en, this message translates to:
  /// **'Total Historical Shifts'**
  String get totalHistoricalShifts;

  /// Current month shifts label
  ///
  /// In en, this message translates to:
  /// **'This Month Shifts'**
  String get currentMonthShifts;

  /// Average earnings per working day
  ///
  /// In en, this message translates to:
  /// **'Avg Per Work Day'**
  String get avgPerWorkDay;

  /// Average expense per spending day
  ///
  /// In en, this message translates to:
  /// **'Avg Per Spend Day'**
  String get avgPerSpendDay;

  /// Number of work days this month
  ///
  /// In en, this message translates to:
  /// **'Work Days (This Month)'**
  String get workDaysThisMonth;

  /// Number of spending days this month
  ///
  /// In en, this message translates to:
  /// **'Spend Days (This Month)'**
  String get spendDaysThisMonth;

  /// Total work days in history
  ///
  /// In en, this message translates to:
  /// **'Total Work Days (All Time)'**
  String get totalWorkDays;

  /// Total spending days in history
  ///
  /// In en, this message translates to:
  /// **'Total Spend Days (All Time)'**
  String get totalSpendDays;

  /// Estimated remaining work days
  ///
  /// In en, this message translates to:
  /// **'Est. Remaining Work Days'**
  String get estimatedRemainingWorkDays;

  /// Estimated remaining spend days
  ///
  /// In en, this message translates to:
  /// **'Est. Remaining Spend Days'**
  String get estimatedRemainingSpendDays;

  /// Projected additional amount
  ///
  /// In en, this message translates to:
  /// **'Projected Additional'**
  String get projectedAdditional;

  /// Premium screen title
  ///
  /// In en, this message translates to:
  /// **'Unlock Premium'**
  String get unlockPremium;

  /// Premium description
  ///
  /// In en, this message translates to:
  /// **'Get access to advanced features and take control of your finances like never before'**
  String get premiumDescription;

  /// Premium features title
  ///
  /// In en, this message translates to:
  /// **'Premium Features'**
  String get premiumFeatures;

  /// Statistics feature title
  ///
  /// In en, this message translates to:
  /// **'Advanced Statistics'**
  String get featureStatistics;

  /// Statistics feature description
  ///
  /// In en, this message translates to:
  /// **'Deep insights into your earnings'**
  String get featureStatisticsDesc;

  /// Financial assistant feature title
  ///
  /// In en, this message translates to:
  /// **'Financial Assistant'**
  String get featureFinancialAssistant;

  /// Financial assistant feature description
  ///
  /// In en, this message translates to:
  /// **'AI-powered predictions & analysis'**
  String get featureFinancialAssistantDesc;

  /// Currency converter feature title
  ///
  /// In en, this message translates to:
  /// **'Currency Converter'**
  String get featureCurrencyConverter;

  /// Currency converter feature description
  ///
  /// In en, this message translates to:
  /// **'Real-time exchange rates'**
  String get featureCurrencyConverterDesc;

  /// More tools feature title
  ///
  /// In en, this message translates to:
  /// **'More Premium Tools'**
  String get featureMoreTools;

  /// More tools feature description
  ///
  /// In en, this message translates to:
  /// **'Exclusive tools & future updates'**
  String get featureMoreToolsDesc;

  /// Most popular badge
  ///
  /// In en, this message translates to:
  /// **'MOST POPULAR'**
  String get mostPopular;

  /// Month label
  ///
  /// In en, this message translates to:
  /// **'month'**
  String get month;

  /// Cancel anytime text
  ///
  /// In en, this message translates to:
  /// **'Cancel anytime'**
  String get cancelAnytime;

  /// Subscribe button text
  ///
  /// In en, this message translates to:
  /// **'Subscribe Now'**
  String get subscribePremium;

  /// Payment coming soon message
  ///
  /// In en, this message translates to:
  /// **'Payment integration coming soon!'**
  String get paymentComingSoon;

  /// Have code question
  ///
  /// In en, this message translates to:
  /// **'Have a redemption code?'**
  String get haveCode;

  /// Enter code hint
  ///
  /// In en, this message translates to:
  /// **'Enter code'**
  String get enterCodeHint;

  /// Activate code button
  ///
  /// In en, this message translates to:
  /// **'Activate Code'**
  String get activateCode;

  /// Please enter code error
  ///
  /// In en, this message translates to:
  /// **'Please enter a code'**
  String get pleaseEnterCode;

  /// Invalid code error
  ///
  /// In en, this message translates to:
  /// **'Invalid code. Please try again.'**
  String get invalidCode;

  /// Premium activated title
  ///
  /// In en, this message translates to:
  /// **'Premium Activated!'**
  String get premiumActivated;

  /// Welcome premium message
  ///
  /// In en, this message translates to:
  /// **'Welcome to EarnTab Premium! You now have access to all premium features.'**
  String get welcomePremium;

  /// Start using premium button
  ///
  /// In en, this message translates to:
  /// **'Start Using Premium'**
  String get startUsingPremium;

  /// Premium required title
  ///
  /// In en, this message translates to:
  /// **'Premium Required'**
  String get premiumRequired;

  /// Premium required description
  ///
  /// In en, this message translates to:
  /// **'This feature is only available for Premium members'**
  String get premiumRequiredDesc;

  /// Get premium button
  ///
  /// In en, this message translates to:
  /// **'Get Premium'**
  String get getPremium;

  /// Premium expiring warning title
  ///
  /// In en, this message translates to:
  /// **'Premium Expiring Soon'**
  String get premiumExpiringTitle;

  /// Premium expiring days message
  ///
  /// In en, this message translates to:
  /// **'Your premium expires in {days} days'**
  String premiumExpiringDays(int days);

  /// Premium expiring today message
  ///
  /// In en, this message translates to:
  /// **'Your premium expires today'**
  String get premiumExpiringToday;

  /// Renew premium button
  ///
  /// In en, this message translates to:
  /// **'Renew'**
  String get renewPremium;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
