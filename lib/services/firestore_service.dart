import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/shift.dart';
import '../models/expense.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get userId => _auth.currentUser?.uid;

  // Shifts Collection
  CollectionReference get _shiftsCollection {
    if (userId == null) throw Exception('User not authenticated');
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('shifts');
  }

  // Expenses Collection
  CollectionReference get _expensesCollection {
    if (userId == null) throw Exception('User not authenticated');
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('expenses');
  }

  // User Profile Document
  DocumentReference get _userDocument {
    if (userId == null) throw Exception('User not authenticated');
    return _firestore.collection('users').doc(userId);
  }

  // ========== SHIFTS ==========
  // Stream getter for shifts
  Stream<List<Shift>> get shiftsStream => getShifts();
  
  Future<String> addShift(Shift shift) async {
    final docRef = await _shiftsCollection.add(shift.toJson());
    return docRef.id;
  }

  Future<void> updateShift(Shift updatedShift) async {
    await _shiftsCollection.doc(updatedShift.id).update(updatedShift.toJson());
  }

  Future<void> deleteShift(String id) async {
    await _shiftsCollection.doc(id).delete();
  }

  Stream<List<Shift>> getShifts() {
    return _shiftsCollection
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Shift.fromJson(data);
      }).toList();
    });
  }

  // ========== EXPENSES ==========
  // Stream getter for expenses
  Stream<List<Expense>> get expensesStream => getExpenses();
  
  Future<String> addExpense(Expense expense) async {
    final docRef = await _expensesCollection.add(expense.toJson());
    return docRef.id;
  }

  Future<void> updateExpense(Expense updatedExpense) async {
    await _expensesCollection.doc(updatedExpense.id).update(updatedExpense.toJson());
  }

  Future<void> deleteExpense(String id) async {
    await _expensesCollection.doc(id).delete();
  }

  Stream<List<Expense>> getExpenses() {
    return _expensesCollection
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Expense.fromJson(data);
      }).toList();
    });
  }

  // ========== USER PROFILE ==========
  Future<void> updateUserProfile(Map<String, dynamic> profileData) async {
    await _userDocument.set(profileData, SetOptions(merge: true));
  }

  Stream<Map<String, dynamic>?> getUserProfile() {
    return _userDocument.snapshots().map((snapshot) {
      if (snapshot.exists) {
        return snapshot.data() as Map<String, dynamic>;
      }
      return null;
    });
  }

  Future<Map<String, dynamic>?> getUserProfileOnce() async {
    final snapshot = await _userDocument.get();
    if (snapshot.exists) {
      return snapshot.data() as Map<String, dynamic>;
    }
    return null;
  }

  // ========== STATISTICS ==========
  Future<Map<String, dynamic>> getStatistics() async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final startOfLastMonth = DateTime(now.year, now.month - 1, 1);
    final endOfLastMonth = DateTime(now.year, now.month, 0);

    // Get current month shifts
    final currentMonthShiftsSnapshot = await _shiftsCollection
        .where('date', isGreaterThanOrEqualTo: startOfMonth.toIso8601String())
        .get();

    // Get last month shifts
    final lastMonthShiftsSnapshot = await _shiftsCollection
        .where('date', isGreaterThanOrEqualTo: startOfLastMonth.toIso8601String())
        .where('date', isLessThanOrEqualTo: endOfLastMonth.toIso8601String())
        .get();

    // Get current month expenses
    final currentMonthExpensesSnapshot = await _expensesCollection
        .where('date', isGreaterThanOrEqualTo: startOfMonth.toIso8601String())
        .get();

    // Calculate statistics
    double currentMonthEarnings = 0;
    double currentMonthHours = 0;
    double lastMonthEarnings = 0;
    double currentMonthExpenses = 0;

    for (var doc in currentMonthShiftsSnapshot.docs) {
      final shift = Shift.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id});
      currentMonthEarnings += shift.estimatedEarnings;
      currentMonthHours += shift.workingHours;
    }

    for (var doc in lastMonthShiftsSnapshot.docs) {
      final shift = Shift.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id});
      lastMonthEarnings += shift.estimatedEarnings;
    }

    for (var doc in currentMonthExpensesSnapshot.docs) {
      final expense = Expense.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id});
      currentMonthExpenses += expense.amount;
    }

    return {
      'currentMonthEarnings': currentMonthEarnings,
      'currentMonthHours': currentMonthHours,
      'lastMonthEarnings': lastMonthEarnings,
      'currentMonthExpenses': currentMonthExpenses,
      'netIncome': currentMonthEarnings - currentMonthExpenses,
    };
  }
}
