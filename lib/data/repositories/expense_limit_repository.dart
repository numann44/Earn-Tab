import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/utils/result.dart';
import '../../core/constants/app_strings.dart';
import '../../models/expense_limit.dart';
import '../../models/expense.dart';
import 'base_repository.dart';

/// Gider limiti verilerini yöneten repository
class ExpenseLimitRepository extends BaseRepository {
  ExpenseLimitRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : super(firestore: firestore, auth: auth);

  /// Expense limits collection referansı
  CollectionReference get _collection =>
      getSubCollection(AppStrings.expenseLimitsCollection);

  /// Tüm limitleri stream olarak getir
  Stream<List<ExpenseLimit>> getLimitsStream() {
    return _collection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return ExpenseLimit.fromJson(data);
      }).toList();
    });
  }

  /// Tüm limitleri bir kere getir
  Future<Result<List<ExpenseLimit>>> getLimits() async {
    return safeCall(() async {
      final snapshot = await _collection.get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return ExpenseLimit.fromJson(data);
      }).toList();
    });
  }

  /// Kategoriye göre limit getir
  Future<Result<ExpenseLimit?>> getLimitByCategory(String category) async {
    return safeCall(() async {
      final snapshot = await _collection
          .where('category', isEqualTo: category)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        return null;
      }

      final data = snapshot.docs.first.data() as Map<String, dynamic>;
      data['id'] = snapshot.docs.first.id;
      return ExpenseLimit.fromJson(data);
    });
  }

  /// Limit ekle veya güncelle
  Future<Result<String>> addOrUpdateLimit(ExpenseLimit limit) async {
    return safeCall(() async {
      // Önce bu kategori için mevcut limit var mı kontrol et
      final existingSnapshot = await _collection
          .where('category', isEqualTo: limit.category)
          .get();

      if (existingSnapshot.docs.isNotEmpty) {
        // Mevcut limiti güncelle
        await _collection
            .doc(existingSnapshot.docs.first.id)
            .update(limit.toJson());
        return existingSnapshot.docs.first.id;
      } else {
        // Yeni limit oluştur
        final docRef = await _collection.add(limit.toJson());
        return docRef.id;
      }
    });
  }

  /// Limit güncelle
  Future<Result<void>> updateLimit(ExpenseLimit limit) async {
    return safeCall(() async {
      await _collection.doc(limit.id).update(limit.toJson());
    });
  }

  /// Limit sil
  Future<Result<void>> deleteLimit(String id) async {
    return safeCall(() async {
      await _collection.doc(id).delete();
    });
  }

  /// Limit aşımını kontrol et
  Future<Result<bool>> wouldExceedLimit({
    required String category,
    required double newAmount,
    required List<Expense> currentExpenses,
  }) async {
    return safeCall(() async {
      final limitResult = await getLimitByCategory(category);
      
      if (limitResult.isFailure) {
        return false;
      }
      
      final limit = limitResult.dataOrNull;
      if (limit == null) {
        return false; // Limit yok, aşım olmaz
      }

      // Periyoda göre başlangıç tarihini hesapla
      final now = DateTime.now();
      DateTime startDate;

      switch (limit.period.toLowerCase()) {
        case 'daily':
          startDate = DateTime(now.year, now.month, now.day);
          break;
        case 'weekly':
          startDate = now.subtract(Duration(days: now.weekday - 1));
          startDate = DateTime(startDate.year, startDate.month, startDate.day);
          break;
        case 'monthly':
        default:
          startDate = DateTime(now.year, now.month, 1);
      }

      // Bu periyottaki harcamaları hesapla
      final periodExpenses = currentExpenses.where((expense) {
        return expense.category == category &&
            expense.date.isAfter(startDate.subtract(const Duration(days: 1)));
      });

      final currentSpending = periodExpenses.fold(0.0, (sum, e) => sum + e.amount);

      return (currentSpending + newAmount) > limit.limitAmount;
    });
  }

  /// Kategori için harcama yüzdesini hesapla
  double calculateUsagePercentage({
    required ExpenseLimit limit,
    required double currentSpending,
  }) {
    if (limit.limitAmount <= 0) return 0;
    return (currentSpending / limit.limitAmount * 100).clamp(0.0, double.infinity);
  }
}
