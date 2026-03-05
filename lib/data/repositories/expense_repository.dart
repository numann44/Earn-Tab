import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/utils/result.dart';
import '../../core/constants/app_strings.dart';
import '../../models/expense.dart';
import 'base_repository.dart';

/// Gider verilerini yöneten repository
class ExpenseRepository extends BaseRepository {
  ExpenseRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : super(firestore: firestore, auth: auth);

  /// Expenses collection referansı
  CollectionReference get _collection =>
      getSubCollection(AppStrings.expensesCollection);

  /// Tüm giderleri stream olarak getir
  Stream<List<Expense>> getExpensesStream() {
    return _collection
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

  /// Tüm giderleri bir kere getir
  Future<Result<List<Expense>>> getExpenses() async {
    return safeCall(() async {
      final snapshot = await _collection.orderBy('date', descending: true).get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Expense.fromJson(data);
      }).toList();
    });
  }

  /// Tek gider getir
  Future<Result<Expense>> getExpenseById(String id) async {
    return safeCall(() async {
      final doc = await _collection.doc(id).get();
      if (!doc.exists) {
        throw Exception('Expense not found');
      }
      final data = doc.data() as Map<String, dynamic>;
      data['id'] = doc.id;
      return Expense.fromJson(data);
    });
  }

  /// Gider ekle
  Future<Result<String>> addExpense(Expense expense) async {
    return safeCall(() async {
      final docRef = await _collection.add(expense.toJson());
      return docRef.id;
    });
  }

  /// Gider güncelle
  Future<Result<void>> updateExpense(Expense expense) async {
    return safeCall(() async {
      await _collection.doc(expense.id).update(expense.toJson());
    });
  }

  /// Gider sil
  Future<Result<void>> deleteExpense(String id) async {
    return safeCall(() async {
      await _collection.doc(id).delete();
    });
  }

  /// Belirli tarih aralığındaki giderleri getir
  Future<Result<List<Expense>>> getExpensesByDateRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    return safeCall(() async {
      final snapshot = await _collection
          .where('date', isGreaterThanOrEqualTo: startDate.toIso8601String())
          .where('date', isLessThanOrEqualTo: endDate.toIso8601String())
          .orderBy('date', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Expense.fromJson(data);
      }).toList();
    });
  }

  /// Kategoriye göre giderleri getir
  Future<Result<List<Expense>>> getExpensesByCategory(String category) async {
    return safeCall(() async {
      final snapshot = await _collection
          .where('category', isEqualTo: category)
          .orderBy('date', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Expense.fromJson(data);
      }).toList();
    });
  }

  /// Bu ayki giderleri getir
  Future<Result<List<Expense>>> getCurrentMonthExpenses() async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0);
    return getExpensesByDateRange(startDate: startOfMonth, endDate: endOfMonth);
  }

  /// Bu haftaki giderleri getir
  Future<Result<List<Expense>>> getCurrentWeekExpenses() async {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));
    return getExpensesByDateRange(
      startDate: DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day),
      endDate: DateTime(endOfWeek.year, endOfWeek.month, endOfWeek.day),
    );
  }

  /// Toplam gideri hesapla
  Future<Result<double>> getTotalExpenses() async {
    final expensesResult = await getExpenses();
    return expensesResult.map((expenses) {
      return expenses.fold(0.0, (sum, expense) => sum + expense.amount);
    });
  }

  /// Kategoriye göre toplam gideri hesapla
  Future<Result<Map<String, double>>> getExpensesByCategories() async {
    final expensesResult = await getExpenses();
    return expensesResult.map((expenses) {
      final Map<String, double> categoryTotals = {};
      for (var expense in expenses) {
        categoryTotals[expense.category] =
            (categoryTotals[expense.category] ?? 0) + expense.amount;
      }
      return categoryTotals;
    });
  }
}
