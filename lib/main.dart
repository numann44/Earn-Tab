import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'firebase_options.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/statistics_screen.dart';
import 'models/shift.dart';
import 'models/expense.dart';
import 'providers/shift_provider.dart';
import 'providers/auth_provider.dart';
import 'services/firestore_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Enable offline persistence for Firestore
  // Mobilde farklı ayarlar kullan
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
      ],
      child: const EarnTabApp(),
    ),
  );
}

class EarnTabApp extends StatelessWidget {
  const EarnTabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EarnTab',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
        ),
      ),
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
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  final FirestoreService _firestoreService = FirestoreService();
  
  // Timer related variables
  bool _isShiftActive = false;
  DateTime? _shiftStartTime;
  Duration _elapsedTime = Duration.zero;
  
  // Period selection for earnings display
  String _selectedPeriod = 'Daily';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Delay to ensure SharedPreferences is ready
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadShiftStartTime();
    });
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Save state before disposing
    if (_isShiftActive && _shiftStartTime != null) {
      _saveShiftStartTime(_shiftStartTime!);
    }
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
      }
    } else if (state == AppLifecycleState.resumed) {
      // Reload state when app comes back
      _loadShiftStartTime();
    }
  }

  void _onItemTapped(int index) {
    if (index == 2) { // + button
      if (_selectedIndex == 1) {
        _showAddExpenseDialog();
      } else if (_selectedIndex == 2) {
        _showAddShiftDialog();
      } else if (_selectedIndex == 0) {
        _showAddShiftDialog();
      }
    } else {
      setState(() {
        if (index > 2) {
          // Adjust index for items after the + button
          _selectedIndex = index - 1;
        } else {
          _selectedIndex = index;
        }
      });
    }
  }

  void _startShift() {
    setState(() {
      _isShiftActive = true;
      _shiftStartTime = DateTime.now();
      _elapsedTime = Duration.zero;
    });
    _saveShiftStartTime(_shiftStartTime!);
    _startTimer();
  }

  void _stopShift() {
    setState(() {
      _isShiftActive = false;
    });
    _clearShiftStartTime();
    _showSaveShiftDialog();
  }

  void _startTimer() {
    if (_isShiftActive && _shiftStartTime != null) {
      Future.delayed(const Duration(seconds: 1), () {
        if (_isShiftActive) {
          setState(() {
            _elapsedTime = DateTime.now().difference(_shiftStartTime!);
          });
          
          // Save every 10 seconds for web reliability
          if (_elapsedTime.inSeconds % 10 == 0) {
            _saveShiftStartTime(_shiftStartTime!);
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
      
      if (isActive && startTimeMillis != null) {
        final startTime = DateTime.fromMillisecondsSinceEpoch(startTimeMillis);
        final now = DateTime.now();
        
        // Check if the shift is not too old (e.g., 24 hours)
        if (now.difference(startTime).inHours < 24) {
          setState(() {
            _isShiftActive = true;
            _shiftStartTime = startTime;
            _elapsedTime = now.difference(startTime);
          });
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
    // Force save for web
    await prefs.reload();
  }

  void _showSaveShiftDialog() {
    final hours = _elapsedTime.inMinutes / 60.0;
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (context) => SaveShiftDialog(
        workingHours: hours,
        onSave: (shift) async {
          Navigator.of(context).pop(); // Close dialog first
          try {
            await _firestoreService.addShift(shift);
            setState(() {
              _elapsedTime = Duration.zero;
              _shiftStartTime = null;
            });
            scaffoldMessenger.showSnackBar(
              const SnackBar(content: Text('Shift saved successfully!')),
            );
          } catch (e) {
            scaffoldMessenger.showSnackBar(
              SnackBar(content: Text('Error saving shift: $e')),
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
      final startOfWeek = today.subtract(Duration(days: weekday - 1)); // Pazartesi
      final endOfWeek = startOfWeek.add(const Duration(days: 6)); // Pazar
      
      filtered = shifts.where((shift) {
        final shiftDate = DateTime(shift.date.year, shift.date.month, shift.date.day);
        return (shiftDate.isAfter(startOfWeek.subtract(const Duration(days: 1))) || 
                shiftDate.isAtSameMomentAs(startOfWeek)) && 
               (shiftDate.isBefore(endOfWeek.add(const Duration(days: 1))) || 
                shiftDate.isAtSameMomentAs(endOfWeek));
      }).toList();
    } else if (period == 'Monthly') {
      // Bu ayın verilerini göster
      filtered = shifts.where((shift) => 
        shift.date.year == now.year && shift.date.month == now.month
      ).toList();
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
      final startOfWeek = today.subtract(Duration(days: weekday - 1)); // Pazartesi
      final endOfWeek = startOfWeek.add(const Duration(days: 6)); // Pazar
      
      filtered = expenses.where((expense) {
        final expenseDate = DateTime(expense.date.year, expense.date.month, expense.date.day);
        return (expenseDate.isAfter(startOfWeek.subtract(const Duration(days: 1))) || 
                expenseDate.isAtSameMomentAs(startOfWeek)) && 
               (expenseDate.isBefore(endOfWeek.add(const Duration(days: 1))) || 
                expenseDate.isAtSameMomentAs(endOfWeek));
      }).toList();
    } else if (period == 'Monthly') {
      // Bu ayın verilerini göster
      filtered = expenses.where((expense) => 
        expense.date.year == now.year && expense.date.month == now.month
      ).toList();
    } else {
      // 'All Time' - tüm verileri göster
      filtered = expenses;
    }

    return filtered;
  }

  void _showAddShiftDialog() {
    showDialog(
      context: context,
      builder: (context) => AddShiftDialog(
        onSave: (shift) async {
          try {
            await _firestoreService.addShift(shift);
            setState(() {
              _selectedIndex = 2; // Shifts sayfası artık index 2'de
            });
          } catch (e) {
            print('Error adding shift: $e');
          }
        },
      ),
    );
  }

  void _showAddExpenseDialog() {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (context) => AddExpenseDialog(
        onSave: (expense) async {
          Navigator.of(context).pop(); // Close dialog first
          try {
            await _firestoreService.addExpense(expense);
            setState(() {
              _selectedIndex = 1; // Expenses sayfası artık index 1'de
            });
            scaffoldMessenger.showSnackBar(
              const SnackBar(content: Text('Expense added successfully!')),
            );
          } catch (e) {
            scaffoldMessenger.showSnackBar(
              SnackBar(content: Text('Error adding expense: $e')),
            );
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
            
            final shifts = _filterShifts(allShifts, _selectedPeriod);
            final expenses = _filterExpenses(allExpenses, _selectedPeriod);
            
            List<Widget> pages = [
              HomeScreen(
                isShiftActive: _isShiftActive,
                elapsedTime: _elapsedTime,
                onStartShift: _startShift,
                onStopShift: _stopShift,
                shifts: shifts,
                expenses: expenses,
                onManualShiftAdd: _showAddShiftDialog,
                selectedPeriod: _selectedPeriod,
                onPeriodChanged: _changePeriod,
              ),
              ExpenseListPage(expenses: allExpenses),
              ShiftSchedulePage(shifts: allShifts),
              StatisticsScreen(
                expenses: allExpenses, 
                shifts: allShifts,
                onTabChange: (index) {
                  setState(() {
                    _selectedIndex = index;
                  });
                },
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
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedIndex = 4; // Profile page index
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
              body: IndexedStack(
                index: _selectedIndex == 4 ? 4 : _selectedIndex,
                children: pages,
              ),
              bottomNavigationBar: BottomNavigationBar(
                type: BottomNavigationBarType.fixed,
                currentIndex: _selectedIndex == 4 ? 0 : (_selectedIndex < 2 ? _selectedIndex : _selectedIndex + 1),
                onTap: _onItemTapped,
                selectedItemColor: Colors.blue,
                unselectedItemColor: Colors.grey,
                backgroundColor: Colors.white,
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.home),
                    label: 'Home',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.receipt_long),
                    label: 'Expenses',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.add_circle, size: 35, color: Colors.blue),
                    label: '',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.work),
                    label: 'Shifts',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.bar_chart),
                    label: 'Statistics',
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

class SaveShiftDialog extends StatefulWidget {
  final double workingHours;
  final void Function(Shift) onSave;

  const SaveShiftDialog({super.key, required this.workingHours, required this.onSave});

  @override
  State<SaveShiftDialog> createState() => _SaveShiftDialogState();
}

class _SaveShiftDialogState extends State<SaveShiftDialog> {
  final _tipsController = TextEditingController();
  final _hourlyRateController = TextEditingController();

  double get estimatedEarnings {
    final tips = double.tryParse(_tipsController.text) ?? 0;
    final hourlyRate = double.tryParse(_hourlyRateController.text) ?? 0;
    return widget.workingHours * hourlyRate + tips;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFE3F2FD),
              Color(0xFFBBDEFB),
            ],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Save Shift',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  const Text(
                    'Working Hours',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  Text(
                    '${widget.workingHours.toStringAsFixed(2)} hours',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Hourly Rate (\$/hour)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller: _hourlyRateController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (value) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: '\$/hour',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tips (Optional)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller: _tipsController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (value) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: '\$',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE1F5FE),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Estimated Earnings',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '\$${estimatedEarnings.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      final tips = double.tryParse(_tipsController.text) ?? 0;
                      final hourlyRate = double.tryParse(_hourlyRateController.text) ?? 0;
                      
                      if (hourlyRate > 0) {
                        final shift = Shift(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          workingHours: widget.workingHours,
                          tips: tips,
                          hourlyRate: hourlyRate,
                          date: DateTime.now(),
                        );
                        widget.onSave(shift);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Save',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AddShiftDialog extends StatefulWidget {
  final void Function(Shift) onSave;

  const AddShiftDialog({super.key, required this.onSave});

  @override
  State<AddShiftDialog> createState() => _AddShiftDialogState();
}

class _AddShiftDialogState extends State<AddShiftDialog> {
  final _hoursController = TextEditingController();
  final _tipsController = TextEditingController();
  final _hourlyRateController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _isSubmitting = false;
  
  bool get isFormValid {
    final hours = double.tryParse(_hoursController.text) ?? 0;
    final hourlyRate = double.tryParse(_hourlyRateController.text) ?? 0;
    return hours > 0 && hourlyRate > 0;
  }

  double get estimatedEarnings {
    final hours = double.tryParse(_hoursController.text) ?? 0;
    final tips = double.tryParse(_tipsController.text) ?? 0;
    final hourlyRate = double.tryParse(_hourlyRateController.text) ?? 0;
    return hours * hourlyRate + tips;
  }

  Color _getStatusColor() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final shiftDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    
    if (shiftDate.isAfter(today)) {
      return Colors.orange; // Planned
    } else if (shiftDate.isAtSameMomentAs(today)) {
      return Colors.green; // Active
    } else {
      return Colors.grey; // Past
    }
  }

  String _getStatusText() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final shiftDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    
    if (shiftDate.isAfter(today)) {
      return 'Planned';
    } else if (shiftDate.isAtSameMomentAs(today)) {
      return 'Today';
    } else {
      return 'Past';
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // Close keyboard when tapping outside text fields
        FocusManager.instance.primaryFocus?.unfocus();
      },
      behavior: HitTestBehavior.opaque,
      child: Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFE3F2FD),
                Color(0xFFBBDEFB),
              ],
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Add Shift',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Working Hours',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: TextField(
                    controller: _hoursController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    onChanged: (value) => setState(() {}),
                    onSubmitted: (_) {
                      FocusScope.of(context).nextFocus();
                    },
                    decoration: const InputDecoration(
                      hintText: 'Hours',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Hourly Rate (\$/hour)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: TextField(
                    controller: _hourlyRateController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    onChanged: (value) => setState(() {}),
                    onSubmitted: (_) {
                      FocusScope.of(context).nextFocus();
                    },
                    decoration: const InputDecoration(
                      hintText: '\$/hour',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Tips (Optional)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: TextField(
                    controller: _tipsController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.done,
                    onChanged: (value) => setState(() {}),
                    onSubmitted: (_) {
                      FocusManager.instance.primaryFocus?.unfocus();
                    },
                    decoration: const InputDecoration(
                      hintText: '\$',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Shift Date',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    FocusManager.instance.primaryFocus?.unfocus();
                    
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime.now().subtract(const Duration(days: 30)),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      setState(() {
                        _selectedDate = date;
                      });
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, size: 20, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text(
                          '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                          style: const TextStyle(fontSize: 16),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getStatusColor(),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _getStatusText(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Estimated Earnings',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF4CAF50),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '\$${estimatedEarnings.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E7D32),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (_isSubmitting || !isFormValid) ? null : () async {
                      setState(() {
                        _isSubmitting = true;
                      });
                      
                      try {
                        FocusManager.instance.primaryFocus?.unfocus();
                        await _addShift(context);
                      } catch (e) {
                        debugPrint('Error adding shift: $e');
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error adding shift: ${e.toString()}'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          setState(() {
                            _isSubmitting = false;
                          });
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade300,
                      disabledForegroundColor: Colors.grey.shade600,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isSubmitting 
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Add Shift',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addShift(BuildContext context) async {
    final hours = double.tryParse(_hoursController.text) ?? 0;
    final tips = double.tryParse(_tipsController.text) ?? 0;
    final hourlyRate = double.tryParse(_hourlyRateController.text) ?? 0;
    
    if (hours > 0 && hourlyRate > 0) {
      final shift = Shift(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        workingHours: hours,
        tips: tips,
        hourlyRate: hourlyRate,
        date: _selectedDate,
      );
      
      if (mounted) {
        Navigator.of(context).pop();
        widget.onSave(shift);
      }
    }
  }
}

class EditShiftDialog extends StatefulWidget {
  final Shift shift;
  final void Function(Shift) onSave;
  final VoidCallback onDelete;

  const EditShiftDialog({
    super.key,
    required this.shift,
    required this.onSave,
    required this.onDelete,
  });

  @override
  State<EditShiftDialog> createState() => _EditShiftDialogState();
}

class _EditShiftDialogState extends State<EditShiftDialog> {
  late TextEditingController _hoursController;
  late TextEditingController _tipsController;
  late TextEditingController _hourlyRateController;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _hoursController = TextEditingController(text: widget.shift.workingHours.toString());
    _tipsController = TextEditingController(text: widget.shift.tips.toString());
    _hourlyRateController = TextEditingController(text: widget.shift.hourlyRate.toString());
    _selectedDate = widget.shift.date;
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _tipsController.dispose();
    _hourlyRateController.dispose();
    super.dispose();
  }

  double get estimatedEarnings {
    final hours = double.tryParse(_hoursController.text) ?? 0;
    final tips = double.tryParse(_tipsController.text) ?? 0;
    final hourlyRate = double.tryParse(_hourlyRateController.text) ?? 0;
    return hours * hourlyRate + tips;
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Shift'),
        content: const Text('Are you sure you want to delete this shift? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close confirmation dialog
              Navigator.pop(context); // Close edit dialog
              widget.onDelete();
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Get keyboard height
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;
    
    return GestureDetector(
      onTap: () {
        // Close keyboard when tapping outside
        FocusManager.instance.primaryFocus?.unfocus();
      },
      behavior: HitTestBehavior.opaque,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: screenHeight * 0.9,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFE3F2FD),
                Color(0xFFBBDEFB),
              ],
            ),
          ),
          child: Padding(
            padding: EdgeInsets.only(
              bottom: keyboardHeight > 0 ? keyboardHeight : 0,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Edit Shift',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: _showDeleteConfirmation,
                      icon: const Icon(Icons.delete, color: Colors.red),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Working Hours',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller: _hoursController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (value) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Hours',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Hourly Rate (\$/hour)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller: _hourlyRateController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (value) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: '\$/hour',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tips (Optional)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller: _tipsController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (value) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: '\$',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Shift Date',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime.now().subtract(const Duration(days: 365)),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (date != null) {
                  setState(() {
                    _selectedDate = date;
                  });
                }
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 20, color: Colors.grey),
                    const SizedBox(width: 8),
                    Text(
                      '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE1F5FE),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Estimated Earnings',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '\$${estimatedEarnings.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      final hours = double.tryParse(_hoursController.text) ?? 0;
                      final tips = double.tryParse(_tipsController.text) ?? 0;
                      final hourlyRate = double.tryParse(_hourlyRateController.text) ?? 0;
                      
                      if (hours > 0 && hourlyRate > 0) {
                        final updatedShift = Shift(
                          id: widget.shift.id,
                          workingHours: hours,
                          tips: tips,
                          hourlyRate: hourlyRate,
                          date: _selectedDate,
                        );
                        Navigator.of(context).pop();
                        widget.onSave(updatedShift);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Save Changes',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}


class ShiftSchedulePage extends StatefulWidget {
  final List<Shift> shifts;

  const ShiftSchedulePage({super.key, required this.shifts});

  @override
  State<ShiftSchedulePage> createState() => _ShiftSchedulePageState();
}

class _ShiftSchedulePageState extends State<ShiftSchedulePage> {
  DateTime _selectedWeek = DateTime.now();
  
  // Haftanın günlerini al
  List<DateTime> get _weekDays {
    final now = _selectedWeek;
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return List.generate(7, (index) => monday.add(Duration(days: index)));
  }
  
  // Belirli bir gün için shift'leri filtrele
  List<Shift> _getShiftsForDay(DateTime day) {
    return widget.shifts.where((shift) {
      return shift.date.year == day.year &&
             shift.date.month == day.month &&
             shift.date.day == day.day;
    }).toList();
  }
  
  // Günün toplam saatlerini hesapla
  double _getTotalHoursForDay(DateTime day) {
    final shifts = _getShiftsForDay(day);
    return shifts.fold(0.0, (sum, shift) => sum + shift.workingHours);
  }
  
  // Günün toplam kazancını hesapla
  double _getTotalEarningsForDay(DateTime day) {
    final shifts = _getShiftsForDay(day);
    return shifts.fold(0.0, (sum, shift) => sum + shift.estimatedEarnings);
  }
  
  // Gün adlarını al
  String _getDayName(DateTime date) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[date.weekday - 1];
  }
  
  // Ay adını al
  String _getMonthName(int month) {
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 
                   'July', 'August', 'September', 'October', 'November', 'December'];
    return months[month - 1];
  }

  void _showShiftDetails(DateTime day) {
    final shifts = _getShiftsForDay(day);
    if (shifts.isEmpty) return;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 5,
              margin: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shift Schedule',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${_getDayName(day)}, ${day.day}/${day.month}/${day.year}',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: shifts.length,
                itemBuilder: (context, index) {
                  final shift = shifts[index];
                  return GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      _showEditShiftDialog(shift);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${shift.workingHours.toStringAsFixed(1)} hours',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: shift.isActive ? Colors.green : 
                                             shift.isPlanned ? Colors.orange : Colors.grey,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      shift.status,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.chevron_right,
                                    color: Colors.grey[400],
                                    size: 20,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.attach_money, size: 16, color: Colors.grey[600]),
                              const SizedBox(width: 4),
                              Text(
                                'Hourly Rate: \$${shift.hourlyRate.toStringAsFixed(2)}/hr',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.card_giftcard, size: 16, color: Colors.grey[600]),
                              const SizedBox(width: 4),
                              Text(
                                'Tips: \$${shift.tips.toStringAsFixed(2)}',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Total Earnings',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                ),
                              ),
                              Text(
                                '\$${shift.estimatedEarnings.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                          if (shifts.length > 1)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'Tap to edit this shift',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.blue[600],
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (shifts.length == 1)
              Padding(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _showEditShiftDialog(shifts.first);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Make Changes',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showEditShiftDialog(Shift shift) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (context) => EditShiftDialog(
        shift: shift,
        onSave: (updatedShift) async {
          try {
            await FirestoreService().updateShift(updatedShift);
            if (mounted) {
              scaffoldMessenger.showSnackBar(
                const SnackBar(content: Text('Shift updated successfully!')),
              );
            }
          } catch (e) {
            if (mounted) {
              scaffoldMessenger.showSnackBar(
                SnackBar(content: Text('Error updating shift: $e')),
              );
            }
          }
        },
        onDelete: () async {
          try {
            await FirestoreService().deleteShift(shift.id);
            if (mounted) {
              scaffoldMessenger.showSnackBar(
                const SnackBar(content: Text('Shift deleted successfully!')),
              );
            }
          } catch (e) {
            if (mounted) {
              scaffoldMessenger.showSnackBar(
                SnackBar(content: Text('Error deleting shift: $e')),
              );
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Shift Schedule',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _selectedWeek,
                          firstDate: DateTime.now().subtract(const Duration(days: 365)),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (date != null) {
                          setState(() {
                            _selectedWeek = date;
                          });
                        }
                      },
                    ),
                  ],
                ),
                Text(
                  'See all Week',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.blue,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          
          // Week Days List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: _weekDays.length,
              itemBuilder: (context, index) {
                final day = _weekDays[index];
                final shifts = _getShiftsForDay(day);
                final totalHours = _getTotalHoursForDay(day);
                final totalEarnings = _getTotalEarningsForDay(day);
                final isToday = day.day == DateTime.now().day && 
                               day.month == DateTime.now().month && 
                               day.year == DateTime.now().year;
                
                return GestureDetector(
                  onTap: shifts.isNotEmpty ? () => _showShiftDetails(day) : null,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isToday ? Colors.blue[50] : Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isToday ? Colors.blue[200]! : Colors.grey[200]!,
                        width: isToday ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        // Day Info
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getDayName(day),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: isToday ? Colors.blue : Colors.black,
                                ),
                              ),
                              Text(
                                '${_getMonthName(day.month)} ${day.day}, ${day.year}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        // Hours and Status
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              if (shifts.isNotEmpty) ...[
                                Text(
                                  '${totalHours.toStringAsFixed(2)} Hours',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  shifts.length == 1 ? '1 Shift' : '${shifts.length} Shifts',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ] else ...[
                                Text(
                                  'OFF',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey[400],
                                  ),
                                ),
                                Text(
                                  'No shifts',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[400],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        
                        // Earnings
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (shifts.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: shifts.any((s) => s.isActive) ? Colors.green[100] :
                                           shifts.any((s) => s.isPlanned) ? Colors.orange[100] : 
                                           Colors.grey[200],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    shifts.any((s) => s.isActive) ? 'Active' :
                                    shifts.any((s) => s.isPlanned) ? 'Planned' : 
                                    'Confirmed',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: shifts.any((s) => s.isActive) ? Colors.green[700] :
                                             shifts.any((s) => s.isPlanned) ? Colors.orange[700] : 
                                             Colors.grey[700],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '\$${totalEarnings.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.green[700],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          
          // Bottom Stats
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 5,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Text(
                      'This Week',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_weekDays.map((d) => _getTotalHoursForDay(d)).fold(0.0, (a, b) => a + b).toStringAsFixed(1)} Hours',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Container(
                  height: 30,
                  width: 1,
                  color: Colors.grey[300],
                ),
                Column(
                  children: [
                    Text(
                      'Average/Day',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(_weekDays.map((d) => _getTotalHoursForDay(d)).fold(0.0, (a, b) => a + b) / 7).toStringAsFixed(1)} Hours',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ExpenseListPage extends StatefulWidget {
  final List<Expense> expenses;

  const ExpenseListPage({super.key, required this.expenses});

  @override
  State<ExpenseListPage> createState() => _ExpenseListPageState();
}

class _ExpenseListPageState extends State<ExpenseListPage> {
  DateTime _selectedWeek = DateTime.now();
  
  // Get week days
  List<DateTime> get _weekDays {
    final now = _selectedWeek;
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return List.generate(7, (index) => monday.add(Duration(days: index)));
  }
  
  // Get expenses for current week
  List<Expense> get _currentWeekExpenses {
    return widget.expenses.where((expense) {
      return _weekDays.any((day) => 
        expense.date.year == day.year &&
        expense.date.month == day.month &&
        expense.date.day == day.day
      );
    }).toList();
  }

  Map<String, List<Expense>> get expensesByCategory {
    Map<String, List<Expense>> grouped = {};
    for (var expense in _currentWeekExpenses) {
      if (!grouped.containsKey(expense.category)) {
        grouped[expense.category] = [];
      }
      grouped[expense.category]!.add(expense);
    }
    return grouped;
  }

  double get totalExpenses {
    return _currentWeekExpenses.fold(0, (sum, expense) => sum + expense.amount);
  }
  
  // Get month name
  String _getMonthName(int month) {
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 
                   'July', 'August', 'September', 'October', 'November', 'December'];
    return months[month - 1];
  }
  
  // Get day name
  String _getDayName(DateTime date) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[date.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    if (widget.expenses.isEmpty) {
return Container(
        width: double.infinity,
        height: double.infinity,
        color: Colors.red[50],
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Track Your Expenses',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.red,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Easily add and categorize your expenses.\nClick + to get started!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.red[700],
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 50),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                _buildCategoryPlaceholder('Food', Icons.restaurant),
                _buildCategoryPlaceholder('Transport', Icons.directions_car),
                _buildCategoryPlaceholder('Market', Icons.shopping_cart),
                _buildCategoryPlaceholder('Fun', Icons.sports_esports),
              ],
            ),
          ],
        ));
    }

    final grouped = expensesByCategory;

    return Container(
      color: Colors.grey[50],
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Expenses Overview',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _selectedWeek,
                          firstDate: DateTime.now().subtract(const Duration(days: 365)),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (date != null) {
                          setState(() {
                            _selectedWeek = date;
                          });
                        }
                      },
                    ),
                  ],
                ),
                Text(
                  '${_getDayName(_weekDays.first)} - ${_getDayName(_weekDays.last)}, ${_getMonthName(_selectedWeek.month)}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          
          // Total Expenses Card
          Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.red[400]!,
                  Colors.red[600]!,
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withOpacity(0.3),
                  spreadRadius: 1,
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Expenses',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '\$${totalExpenses.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet,
                    size: 30,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          
          // Categories List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: grouped.keys.length,
              itemBuilder: (context, index) {
                final category = grouped.keys.elementAt(index);
                final categoryExpenses = grouped[category]!;
                final categoryTotal = categoryExpenses.fold(0.0, (sum, expense) => sum + expense.amount);
                final percentage = totalExpenses > 0 ? (categoryTotal / totalExpenses * 100) : 0.0;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.08),
                        spreadRadius: 1,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      childrenPadding: const EdgeInsets.symmetric(horizontal: 20),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _getCategoryColor(category).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          _getCategoryIconData(category),
                          color: _getCategoryColor(category),
                          size: 24,
                        ),
                      ),
                      title: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            category,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            '${percentage.toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${categoryExpenses.length} transactions',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            Text(
                              '\$${categoryTotal.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _getCategoryColor(category),
                              ),
                            ),
                          ],
                        ),
                      ),
                      children: categoryExpenses.map((expense) {
                        return GestureDetector(
                          onTap: () {
                            final scaffoldMessenger = ScaffoldMessenger.of(context);
                            showDialog(
                              context: context,
                              builder: (context) => EditExpenseDialog(
                                expense: expense,
                                onSave: (updatedExpense) async {
                                  Navigator.of(context).pop();
                                  try {
                                    await FirestoreService().updateExpense(updatedExpense);
                                    scaffoldMessenger.showSnackBar(
                                      const SnackBar(content: Text('Expense updated successfully!')),
                                    );
                                  } catch (e) {
                                    scaffoldMessenger.showSnackBar(
                                      SnackBar(content: Text('Error updating expense: $e')),
                                    );
                                  }
                                },
                                onDelete: () async {
                                  try {
                                    await FirestoreService().deleteExpense(expense.id);
                                    scaffoldMessenger.showSnackBar(
                                      const SnackBar(content: Text('Expense deleted successfully!')),
                                    );
                                  } catch (e) {
                                    scaffoldMessenger.showSnackBar(
                                      SnackBar(content: Text('Error deleting expense: $e')),
                                    );
                                  }
                                },
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.grey.withOpacity(0.1),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        expense.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Text(
                                            DateFormat('MMM d, yyyy').format(expense.date),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                          if (expense.date.isAfter(DateTime.now())) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.orange[100],
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                'Planned',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.orange[700],
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      '\$${expense.amount.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      Icons.chevron_right,
                                      size: 20,
                                      color: Colors.grey[400],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
          ),
          
          // Bottom Stats Bar
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 5,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('This Month', '\$${totalExpenses.toStringAsFixed(0)}', Colors.red),
                Container(height: 30, width: 1, color: Colors.grey[300]),
                _buildStatItem('Daily Avg', '\$${(totalExpenses / 30).toStringAsFixed(0)}', Colors.orange),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPlaceholder(String category, IconData icon) {
    return Container(
      margin: const EdgeInsets.all(10),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 2,
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              icon,
              size: 40,
              color: _getCategoryColor(category),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            category,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.blueGrey[700],
            ),
          ),
        ],
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return Colors.orange;
      case 'transport':
        return Colors.blue;
      case 'market':
        return Colors.green;
      case 'fun':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getCategoryIconData(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return Icons.restaurant;
      case 'transport':
        return Icons.directions_car;
      case 'market':
        return Icons.shopping_cart;
      case 'fun':
        return Icons.sports_esports;
      default:
        return Icons.receipt;
    }
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

class AddExpenseDialog extends StatefulWidget {
  final void Function(Expense) onSave;

  const AddExpenseDialog({super.key, required this.onSave});

  @override
  State<AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends State<AddExpenseDialog> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String _selectedCategory = 'Food';
  
  final List<String> _categories = ['Food', 'Transport', 'Market', 'Fun'];

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.orange[50]!,
              Colors.deepOrange[100]!,
            ],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Add Expense',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text('Expense Title'),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Expense Amount'),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  hintText: '\$',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Date'),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (date != null) {
                            setState(() {
                              _selectedDate = date;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 16),
                              const SizedBox(width: 8),
                              Text('${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Category'),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedCategory,
                            isExpanded: true,
                            items: _categories.map((category) {
                              return DropdownMenuItem(
                                value: category,
                                child: Text(category),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _selectedCategory = value;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      final title = _titleController.text.trim();
                      // Replace comma with dot for decimal parsing
                      final amountText = _amountController.text.replaceAll(',', '.');
                      final amount = double.tryParse(amountText) ?? 0;
                      
                      if (title.isNotEmpty && amount > 0) {
                        final expense = Expense(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          title: title,
                          amount: amount,
                          date: _selectedDate,
                          category: _selectedCategory,
                        );
                        widget.onSave(expense);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepOrange,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Add', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class EditExpenseDialog extends StatefulWidget {
  final Expense expense;
  final void Function(Expense) onSave;
  final VoidCallback onDelete;

  const EditExpenseDialog({
    super.key,
    required this.expense,
    required this.onSave,
    required this.onDelete,
  });

  @override
  State<EditExpenseDialog> createState() => _EditExpenseDialogState();
}

class _EditExpenseDialogState extends State<EditExpenseDialog> {
  late TextEditingController _titleController;
  late TextEditingController _amountController;
  late DateTime _selectedDate;
  late String _selectedCategory;
  
  final List<String> _categories = ['Food', 'Transport', 'Market', 'Fun'];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.expense.title);
    _amountController = TextEditingController(text: widget.expense.amount.toString());
    _selectedDate = widget.expense.date;
    _selectedCategory = widget.expense.category;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Expense'),
        content: const Text('Are you sure you want to delete this expense? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close confirmation dialog
              Navigator.pop(context); // Close edit dialog
              widget.onDelete();
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.orange[50]!,
              Colors.deepOrange[100]!,
            ],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Edit Expense',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: _showDeleteConfirmation,
                      icon: const Icon(Icons.delete, color: Colors.red),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text('Expense Title'),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Expense Amount'),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  hintText: '\$',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Date'),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (date != null) {
                            setState(() {
                              _selectedDate = date;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 16),
                              const SizedBox(width: 8),
                              Text('${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Category'),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedCategory,
                            isExpanded: true,
                            items: _categories.map((category) {
                              return DropdownMenuItem(
                                value: category,
                                child: Text(category),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _selectedCategory = value;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      final title = _titleController.text.trim();
                      // Replace comma with dot for decimal parsing
                      final amountText = _amountController.text.replaceAll(',', '.');
                      final amount = double.tryParse(amountText) ?? 0;
                      
                      if (title.isNotEmpty && amount > 0) {
                        final updatedExpense = Expense(
                          id: widget.expense.id,
                          title: title,
                          amount: amount,
                          date: _selectedDate,
                          category: _selectedCategory,
                        );
                        widget.onSave(updatedExpense);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Save Changes', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

