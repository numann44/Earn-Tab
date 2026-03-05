import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/utils/result.dart';
import '../../core/constants/app_strings.dart';
import '../../models/earning_goal.dart';
import 'base_repository.dart';

/// Kazanç hedefi verilerini yöneten repository
class GoalRepository extends BaseRepository {
  GoalRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : super(firestore: firestore, auth: auth);

  /// Earning goals collection referansı
  CollectionReference get _collection =>
      getSubCollection(AppStrings.earningGoalsCollection);

  /// Tüm hedefleri stream olarak getir
  Stream<List<EarningGoal>> getGoalsStream() {
    return _collection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return EarningGoal.fromFirestore(doc);
      }).toList();
    });
  }

  /// Tüm hedefleri bir kere getir
  Future<Result<List<EarningGoal>>> getGoals() async {
    return safeCall(() async {
      final snapshot = await _collection.get();
      return snapshot.docs.map((doc) {
        return EarningGoal.fromFirestore(doc);
      }).toList();
    });
  }

  /// Aktif hedefi getir (sadece bir tane olabilir)
  Future<Result<EarningGoal?>> getActiveGoal() async {
    return safeCall(() async {
      final snapshot = await _collection.limit(1).get();
      if (snapshot.docs.isEmpty) {
        return null;
      }
      return EarningGoal.fromFirestore(snapshot.docs.first);
    });
  }

  /// Hedef ekle (mevcut hedefi siler ve yenisini ekler)
  Future<Result<String>> addGoal(EarningGoal goal) async {
    return safeCall(() async {
      // Önce mevcut hedefleri sil (sadece bir hedef olabilir)
      final existingGoals = await _collection.get();
      for (var doc in existingGoals.docs) {
        await doc.reference.delete();
      }

      final docRef = await _collection.add(goal.toFirestore());
      return docRef.id;
    });
  }

  /// Hedef güncelle
  Future<Result<void>> updateGoal(EarningGoal goal) async {
    return safeCall(() async {
      await _collection.doc(goal.id).update(goal.toFirestore());
    });
  }

  /// Hedef sil
  Future<Result<void>> deleteGoal(String id) async {
    return safeCall(() async {
      await _collection.doc(id).delete();
    });
  }

  /// Hedef ilerleme yüzdesini hesapla
  double calculateProgress({
    required EarningGoal goal,
    required double currentNetEarnings,
  }) {
    if (goal.targetAmount <= 0) return 0;
    return (currentNetEarnings / goal.targetAmount).clamp(0.0, 1.0);
  }

  /// Kalan gün sayısını hesapla
  int calculateRemainingDays(EarningGoal goal) {
    final now = DateTime.now();
    return goal.targetDate.difference(now).inDays;
  }

  /// Hedef süresi dolmuş mu
  bool isGoalOverdue(EarningGoal goal) {
    return calculateRemainingDays(goal) < 0;
  }
}
