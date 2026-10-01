import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:io' show Platform;
import 'home_screen.dart';
import 'statistics_screen.dart';
import 'more_screen.dart';
import 'profile_screen.dart';
import 'shift_schedule_page.dart';
import 'expense_list_page.dart';
import '../models/shift.dart';
import '../models/expense.dart';
import '../models/user.dart';
import '../widgets/dialogs/job_picker_dropdown.dart';
import '../services/firestore_service.dart';
import '../services/goal_notification_service.dart';
import '../services/planned_shift_notification_service.dart';
import '../services/daily_reminder_service.dart';
import '../services/smart_notification_service.dart';
import '../services/shift_timer_notification_service.dart';
import '../core/utils/localized_app_text.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../widgets/dialogs/add_shift_dialog.dart';
import '../widgets/dialogs/save_shift_dialog.dart';
import '../l10n/app_localizations.dart';
import '../services/premium_service.dart';
import 'premium_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  final FirestoreService _firestoreService = FirestoreService();
  final GoalNotificationService _goalNotificationService =
      GoalNotificationService();
  final PlannedShiftNotificationService _plannedShiftNotificationService =
      PlannedShiftNotificationService();
  final SmartNotificationService _smartNotificationService =
      SmartNotificationService();
  final ShiftTimerNotificationService _shiftTimerNotificationService =
      ShiftTimerNotificationService();

  // Method channel for Android native communication
  static const platform = MethodChannel('com.example.earn_tab/notifications');

  // Timer related variables
  bool _isShiftActive = false;
  DateTime? _shiftStartTime;
  Duration _elapsedTime = Duration.zero;
  double _currentHourlyRate = 0.0;
  double _earnedAmount = 0.0;
  String? _currentJobId;
  String? _currentJobName;

  // Period selection for earnings display
  String _selectedPeriod = 'Daily';

  // iOS email verification auto-check timer
  Timer? _emailVerificationTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Initialize goal notification service
    _goalNotificationService.initialize();
    // Initialize planned shift notification service
    _plannedShiftNotificationService.initialize();
    // Initialize smart notification service (replaces old daily reminder)
    _smartNotificationService.initialize();

    // Setup method channel handler for Android
    if (!kIsWeb && Platform.isAndroid) {
      platform.setMethodCallHandler((call) async {
        if (call.method == 'rescheduleNotifications') {
          // Reschedule all notifications when requested by native side
          await _plannedShiftNotificationService.initialize();
          await _smartNotificationService.initialize();
          await _goalNotificationService.initialize();
          return true;
        }
        return false;
      });
    }

    // Optionally request FCM token for debugging/logging
    // Keep old daily reminder for backward compatibility but it won't send notifications
    DailyReminderService.initialize();
    // Delay to ensure SharedPreferences is ready
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadShiftStartTime();
      _startEmailVerificationCheckForIOS();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _emailVerificationTimer?.cancel();
    // Save state before disposing
    if (_isShiftActive && _shiftStartTime != null) {
      _saveShiftStartTime(_shiftStartTime!);
      _saveEarnedAmount(_earnedAmount);
    }
    _isShiftActive = false;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.inactive) {
      // Save state when app goes to background
      if (_isShiftActive && _shiftStartTime != null) {
        _saveShiftStartTime(_shiftStartTime!);
        _saveEarnedAmount(_earnedAmount);
        if (Platform.isIOS) {
          _shiftTimerNotificationService.showActiveShiftNotification(
            _shiftStartTime!,
            hourlyRate: _currentHourlyRate,
          );
        }
      }
    } else if (state == AppLifecycleState.resumed) {
      // Reload state when app comes back
      _loadShiftStartTime();

      // On iOS, dismiss/cancel the active shift notification when the user returns to the app
      if (Platform.isIOS && _isShiftActive) {
        _shiftTimerNotificationService.cancelActiveShiftNotification();
      }

      // Refresh notifications when app resumes
      _smartNotificationService.refreshNotifications();
    }
  }

  void _onItemTapped(int index) {
    // Check if trying to access Statistics (index 3)
    if (index == 3) {
      final premiumService = Provider.of<PremiumService>(
        context,
        listen: false,
      );
      if (!premiumService.isPremium) {
        _showPremiumScreen();
        return;
      }
    }
    setState(() {
      _selectedIndex = index;
    });
  }

  void _showPremiumScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PremiumScreen()),
    ).then((result) {
      if (result == true) {
        // Premium activated, refresh the state
        setState(() {});
      }
    });
  }

  void _startShift() {
    final jobs =
        Provider.of<AuthProvider>(context, listen: false).userProfile?.jobs ??
        [];
    final hourlyRateController = TextEditingController();
    String? selectedJobId;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(AppLocalizations.of(context)!.enterHourlyRateDialog),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  JobPickerDropdown(
                    jobs: jobs,
                    selectedJobId: selectedJobId,
                    onChanged: (job) {
                      setDialogState(() {
                        selectedJobId = job?.id;
                        if (job?.hourlyRate != null) {
                          hourlyRateController.text = job!.hourlyRate!
                              .toStringAsFixed(2);
                        }
                      });
                    },
                  ),
                  TextField(
                    controller: hourlyRateController,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)!.hourlyRate,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: Text(AppLocalizations.of(context)!.cancel),
                ),
                ElevatedButton(
                  onPressed: () {
                    final rate = double.tryParse(hourlyRateController.text);
                    if (rate != null && rate > 0) {
                      Job? selectedJob;
                      if (selectedJobId != null) {
                        for (final job in jobs) {
                          if (job.id == selectedJobId) {
                            selectedJob = job;
                            break;
                          }
                        }
                      }

                      final startTime = DateTime.now();
                      setState(() {
                        _currentHourlyRate = rate;
                        _currentJobId = selectedJob?.id;
                        _currentJobName = selectedJob?.position;
                        _isShiftActive = true;
                        _shiftStartTime = startTime;
                        _elapsedTime = Duration.zero;
                        _earnedAmount = 0.0;
                      });
                      _saveShiftStartTime(_shiftStartTime!);
                      _shiftTimerNotificationService
                          .showActiveShiftNotification(
                            startTime,
                            hourlyRate: rate,
                          );
                      _startTimer();
                      Navigator.of(context).pop();
                    }
                  },
                  child: Text(AppLocalizations.of(context)!.startShiftButton),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _stopShift() {
    setState(() {
      _isShiftActive = false;
    });
    _clearShiftStartTime();
    _shiftTimerNotificationService.cancelActiveShiftNotification();
    _showSaveShiftDialog();
  }

  void _startTimer() {
    if (_isShiftActive && _shiftStartTime != null) {
      Future.delayed(const Duration(seconds: 1), () {
        if (!mounted) return;
        if (_isShiftActive) {
          setState(() {
            _elapsedTime = DateTime.now().difference(_shiftStartTime!);
            // Calculate earnings based on hourly rate
            _earnedAmount =
                (_currentHourlyRate / 3600) * _elapsedTime.inSeconds;
          });

          // Save every 10 seconds for web reliability
          if (_elapsedTime.inSeconds % 10 == 0) {
            _saveShiftStartTime(_shiftStartTime!);
            _saveEarnedAmount(_earnedAmount); // Kazanılan miktarı kaydet
          }

          _startTimer();
        }
      });
    }
  }

  Future<void> _saveShiftStartTime(DateTime startTime) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('shiftStartTime', startTime.millisecondsSinceEpoch);
    await prefs.setBool('isShiftActive', true);
    await prefs.setDouble(
      'currentHourlyRate',
      _currentHourlyRate,
    ); // Saatlik ücreti kaydet
    if (_currentJobId != null) {
      await prefs.setString('currentJobId', _currentJobId!);
    } else {
      await prefs.remove('currentJobId');
    }
    if (_currentJobName != null) {
      await prefs.setString('currentJobName', _currentJobName!);
    } else {
      await prefs.remove('currentJobName');
    }
    // Force save for web
    await prefs.reload();
  }

  Future<void> _saveEarnedAmount(double amount) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('earnedAmount', amount);
    // Force save for web
    await prefs.reload();
  }

  Future<void> _loadShiftStartTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Force reload for web
      await prefs.reload();

      final isActive = prefs.getBool('isShiftActive') ?? false;
      final startTimeMillis = prefs.getInt('shiftStartTime');
      final savedHourlyRate = prefs.getDouble('currentHourlyRate') ?? 0.0;
      final savedEarnedAmount = prefs.getDouble('earnedAmount') ?? 0.0;
      final savedJobId = prefs.getString('currentJobId');
      final savedJobName = prefs.getString('currentJobName');

      if (isActive && startTimeMillis != null) {
        final startTime = DateTime.fromMillisecondsSinceEpoch(startTimeMillis);
        final now = DateTime.now();

        // Check if the shift is not too old (e.g., 24 hours)
        if (now.difference(startTime).inHours < 24) {
          setState(() {
            _isShiftActive = true;
            _shiftStartTime = startTime;
            _elapsedTime = now.difference(startTime);
            _currentHourlyRate = savedHourlyRate;
            _earnedAmount = savedEarnedAmount;
            _currentJobId = savedJobId;
            _currentJobName = savedJobName;
          });
          _shiftTimerNotificationService.showActiveShiftNotification(
            startTime,
            hourlyRate: savedHourlyRate,
          );
          _startTimer();
        } else {
          // Clear old shift
          await _clearShiftStartTime();
        }
      }
    } catch (e) {
      // Error loading shift start time
    }
  }

  Future<void> _clearShiftStartTime() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('shiftStartTime');
    await prefs.setBool('isShiftActive', false);
    await prefs.remove('earnedAmount');
    await prefs.remove('currentHourlyRate');
    await prefs.remove('currentJobId');
    await prefs.remove('currentJobName');
    // Force save for web
    await prefs.reload();

    _shiftTimerNotificationService.cancelActiveShiftNotification();

    setState(() {
      _earnedAmount = 0.0;
      _currentHourlyRate = 0.0;
      _currentJobId = null;
      _currentJobName = null;
    });
  }

  void _showSaveShiftDialog() {
    final hours = _elapsedTime.inMinutes / 60.0;
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => SaveShiftDialog(
        workingHours: hours,
        initialHourlyRate: _currentHourlyRate > 0 ? _currentHourlyRate : null,
        initialJobId: _currentJobId,
        initialJobTitle: _currentJobName,
        onSave: (shift) async {
          Navigator.of(context).pop(); // Close dialog first
          try {
            await _firestoreService.addShift(shift);

            // Update progress for periodic notifications
            final goals = await _firestoreService.earningGoalsStream.first;
            final allShifts = await _firestoreService.shiftsStream.first;
            final allExpenses = await _firestoreService.expensesStream.first;
            await _goalNotificationService.checkGoalProgressReminder(
              goals: goals,
              shifts: allShifts,
              expenses: allExpenses,
            );

            // Check for smart notifications (new system)
            await _smartNotificationService.checkShiftsAndNotify(allShifts);
            if (!mounted) return;

            setState(() {
              _elapsedTime = Duration.zero;
              _shiftStartTime = null;
            });
            if (!mounted || !scaffoldMessenger.mounted) return;
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Text(LocalizedAppText.shiftSavedSuccessfully(context)),
              ),
            );
          } catch (e) {
            if (!mounted || !scaffoldMessenger.mounted) return;
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Text(LocalizedAppText.errorSavingShift(context, e)),
              ),
            );
          }
        },
      ),
    );
  }

  void _changePeriod(String period) {
    setState(() {
      _selectedPeriod = period;
    });
  }

  void _startEmailVerificationCheckForIOS() {
    // Only start timer on iOS platform
    if (!kIsWeb && Platform.isIOS) {
      _emailVerificationTimer = Timer.periodic(const Duration(seconds: 5), (
        timer,
      ) async {
        try {
          final authProvider = Provider.of<AuthProvider>(
            context,
            listen: false,
          );
          await authProvider.checkEmailVerification();
        } catch (e) {
          // Silently handle errors to avoid disrupting user experience
          debugPrint('Email verification check error: $e');
        }
      });
    }
  }

  List<Shift> _filterShifts(List<Shift> shifts, String period) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    List<Shift> filtered;

    if (period == 'Daily') {
      // Bugünün verilerini göster
      filtered = shifts.where((shift) {
        return shift.date.year == now.year &&
            shift.date.month == now.month &&
            shift.date.day == now.day;
      }).toList();
    } else if (period == 'Weekly') {
      // Bu haftanın verilerini göster (Pazartesi-Pazar)
      final weekday = now.weekday;
      final startOfWeek = today.subtract(
        Duration(days: weekday - 1),
      ); // Pazartesi
      final endOfWeek = startOfWeek.add(const Duration(days: 6)); // Pazar

      filtered = shifts.where((shift) {
        final shiftDate = DateTime(
          shift.date.year,
          shift.date.month,
          shift.date.day,
        );
        return (shiftDate.isAfter(
                  startOfWeek.subtract(const Duration(days: 1)),
                ) ||
                shiftDate.isAtSameMomentAs(startOfWeek)) &&
            (shiftDate.isBefore(endOfWeek.add(const Duration(days: 1))) ||
                shiftDate.isAtSameMomentAs(endOfWeek));
      }).toList();
    } else if (period == 'Monthly') {
      // Bu ayın verilerini göster
      filtered = shifts
          .where(
            (shift) =>
                shift.date.year == now.year && shift.date.month == now.month,
          )
          .toList();
    } else {
      // 'All Time' - tüm verileri göster
      filtered = shifts;
    }

    return filtered;
  }

  List<Expense> _filterExpenses(List<Expense> expenses, String period) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    List<Expense> filtered;

    if (period == 'Daily') {
      // Bugünün verilerini göster
      filtered = expenses.where((expense) {
        return expense.date.year == now.year &&
            expense.date.month == now.month &&
            expense.date.day == now.day;
      }).toList();
    } else if (period == 'Weekly') {
      // Bu haftanın verilerini göster (Pazartesi-Pazar)
      final weekday = now.weekday;
      final startOfWeek = today.subtract(
        Duration(days: weekday - 1),
      ); // Pazartesi
      final endOfWeek = startOfWeek.add(const Duration(days: 6)); // Pazar

      filtered = expenses.where((expense) {
        final expenseDate = DateTime(
          expense.date.year,
          expense.date.month,
          expense.date.day,
        );
        return (expenseDate.isAfter(
                  startOfWeek.subtract(const Duration(days: 1)),
                ) ||
                expenseDate.isAtSameMomentAs(startOfWeek)) &&
            (expenseDate.isBefore(endOfWeek.add(const Duration(days: 1))) ||
                expenseDate.isAtSameMomentAs(endOfWeek));
      }).toList();
    } else if (period == 'Monthly') {
      // Bu ayın verilerini göster
      filtered = expenses
          .where(
            (expense) =>
                expense.date.year == now.year &&
                expense.date.month == now.month,
          )
          .toList();
    } else {
      // 'All Time' - tüm verileri göster
      filtered = expenses;
    }

    return filtered;
  }

  void _showAddShiftDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AddShiftDialog(
        onSave: (shift) async {
          try {
            await _firestoreService.addShift(shift);

            // Update progress for periodic notifications
            final goals = await _firestoreService.earningGoalsStream.first;
            final allShifts = await _firestoreService.shiftsStream.first;
            final allExpenses = await _firestoreService.expensesStream.first;
            await _goalNotificationService.checkGoalProgressReminder(
              goals: goals,
              shifts: allShifts,
              expenses: allExpenses,
            );

            setState(() {
              _selectedIndex = 2; // Shifts sayfası artık index 2'de
            });
          } catch (e) {
            debugPrint('Error adding shift: $e');
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Shift>>(
      stream: _firestoreService.shiftsStream,
      builder: (context, shiftsSnapshot) {
        return StreamBuilder<List<Expense>>(
          stream: _firestoreService.expensesStream,
          builder: (context, expensesSnapshot) {
            final allShifts = shiftsSnapshot.data ?? [];
            final allExpenses = expensesSnapshot.data ?? [];

            // Trigger smart notification check when data is loaded
            if (shiftsSnapshot.hasData) {
              debugPrint(
                'MainScreen: shiftsSnapshot has data, triggering notification check with ${allShifts.length} shifts',
              );
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _smartNotificationService.checkShiftsAndNotify(allShifts);
              });
            } else {
              debugPrint('MainScreen: shiftsSnapshot has no data yet');
            }

            final shifts = _filterShifts(allShifts, _selectedPeriod);
            final expenses = _filterExpenses(allExpenses, _selectedPeriod);

            List<Widget> pages = [
              HomeScreen(
                isShiftActive: _isShiftActive,
                elapsedTime: _elapsedTime,
                earnedAmount: _earnedAmount,
                hourlyRate: _currentHourlyRate,
                onStartShift: _startShift,
                onStopShift: _stopShift,
                shifts: shifts,
                expenses: expenses,
                allShifts: allShifts,
                allExpenses: allExpenses,
                onManualShiftAdd: _showAddShiftDialog,
                selectedPeriod: _selectedPeriod,
                onPeriodChanged: _changePeriod,
              ),
              ExpenseListPage(expenses: allExpenses),
              ShiftSchedulePage(
                shifts: allShifts,
                plannedShiftNotificationService:
                    _plannedShiftNotificationService,
              ),
              StatisticsScreen(
                expenses: allExpenses,
                shifts: allShifts,
                onTabChange: (index) {
                  setState(() {
                    _selectedIndex = index;
                  });
                },
              ),
              MoreScreen(
                onNavigateToProfile: () {
                  setState(() {
                    _selectedIndex = 5; // Navigate to ProfileScreen
                  });
                },
                allShifts: allShifts,
                allExpenses: allExpenses,
              ),
              const ProfileScreen(),
            ];

            return Scaffold(
              backgroundColor: const Color(0xFF1976D2),
              appBar: AppBar(
                title: const Text('EarnTab'),
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                elevation: 0,
                actions: [
                  // Language toggle button
                  Consumer<LanguageProvider>(
                    builder: (context, languageProvider, child) {
                      return GestureDetector(
                        onTap: () {
                          // Toggle between English and Turkish
                          languageProvider.toggleLanguage();
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.language,
                                size: 16,
                                color: Colors.grey[700],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                languageProvider.currentLocale.languageCode
                                    .toUpperCase(),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 12),
                  // Profile button
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedIndex = 5; // Profile page index
                      });
                    },
                    child: const CircleAvatar(
                      radius: 16,
                      backgroundColor: Colors.grey,
                      child: Icon(Icons.person, color: Colors.white, size: 20),
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
              ),
              body: IndexedStack(index: _selectedIndex, children: pages),
              bottomNavigationBar: BottomNavigationBar(
                type: BottomNavigationBarType.fixed,
                currentIndex: _selectedIndex > 4 ? 0 : _selectedIndex,
                onTap: _onItemTapped,
                selectedItemColor: Colors.blue,
                unselectedItemColor: Colors.grey,
                backgroundColor: Colors.white,
                items: [
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.home),
                    label: AppLocalizations.of(context)!.home,
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.receipt_long),
                    label: AppLocalizations.of(context)!.expenses,
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.work),
                    label: AppLocalizations.of(context)!.shifts,
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.bar_chart),
                    label: AppLocalizations.of(context)!.statistics,
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.more_horiz),
                    label: AppLocalizations.of(context)!.more,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
