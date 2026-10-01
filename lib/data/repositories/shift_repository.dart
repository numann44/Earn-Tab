import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/result.dart';
import '../../core/constants/app_strings.dart';
import '../../models/shift.dart';
import 'base_repository.dart';

/// Vardiya verilerini yöneten repository
class ShiftRepository extends BaseRepository {
  ShiftRepository({super.firestore, super.auth});

  /// Shifts collection referansı
  CollectionReference get _collection =>
      getSubCollection(AppStrings.shiftsCollection);

  /// Tüm vardiyaları stream olarak getir
  Stream<List<Shift>> getShiftsStream() {
    return _collection.orderBy('date', descending: true).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Shift.fromJson(data);
      }).toList();
    });
  }

  /// Tüm vardiyaları bir kere getir
  Future<Result<List<Shift>>> getShifts() async {
    return safeCall(() async {
      final snapshot = await _collection
          .orderBy('date', descending: true)
          .get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Shift.fromJson(data);
      }).toList();
    });
  }

  /// Tek vardiya getir
  Future<Result<Shift>> getShiftById(String id) async {
    return safeCall(() async {
      final doc = await _collection.doc(id).get();
      if (!doc.exists) {
        throw Exception('Shift not found');
      }
      final data = doc.data() as Map<String, dynamic>;
      data['id'] = doc.id;
      return Shift.fromJson(data);
    });
  }

  /// Vardiya ekle
  Future<Result<String>> addShift(Shift shift) async {
    return safeCall(() async {
      final docRef = await _collection.add(shift.toJson());
      return docRef.id;
    });
  }

  /// Planlı vardiya ekle
  Future<Result<Shift>> addPlannedShift({
    required DateTime date,
    required String startTime,
    required String endTime,
    String? jobId,
    String? jobTitle,
  }) async {
    return safeCall(() async {
      final plannedShift = Shift(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        date: date,
        workingHours: 0,
        hourlyRate: 0,
        isPlannedShift: true,
        plannedStartTime: startTime,
        plannedEndTime: endTime,
        notes: 'Planned shift - details to be filled later',
        jobId: jobId,
        jobTitle: jobTitle,
      );

      final docRef = await _collection.add(plannedShift.toJson());

      return Shift(
        id: docRef.id,
        date: plannedShift.date,
        workingHours: plannedShift.workingHours,
        hourlyRate: plannedShift.hourlyRate,
        isPlannedShift: plannedShift.isPlannedShift,
        plannedStartTime: plannedShift.plannedStartTime,
        plannedEndTime: plannedShift.plannedEndTime,
        notes: plannedShift.notes,
        jobId: plannedShift.jobId,
        jobTitle: plannedShift.jobTitle,
      );
    });
  }

  /// Vardiya güncelle
  Future<Result<void>> updateShift(Shift shift) async {
    return safeCall(() async {
      await _collection.doc(shift.id).update(shift.toJson());
    });
  }

  /// Vardiya sil
  Future<Result<void>> deleteShift(String id) async {
    return safeCall(() async {
      await _collection.doc(id).delete();
    });
  }

  /// Belirli tarih aralığındaki vardiyaları getir
  Future<Result<List<Shift>>> getShiftsByDateRange({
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
        return Shift.fromJson(data);
      }).toList();
    });
  }

  /// Bu ayki vardiyaları getir
  Future<Result<List<Shift>>> getCurrentMonthShifts() async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0);
    return getShiftsByDateRange(startDate: startOfMonth, endDate: endOfMonth);
  }

  /// Bu haftaki vardiyaları getir
  Future<Result<List<Shift>>> getCurrentWeekShifts() async {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));
    return getShiftsByDateRange(
      startDate: DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day),
      endDate: DateTime(endOfWeek.year, endOfWeek.month, endOfWeek.day),
    );
  }

  /// Bugünkü vardiyaları getir
  Future<Result<List<Shift>>> getTodayShifts() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    return getShiftsByDateRange(startDate: today, endDate: tomorrow);
  }

  /// Toplam kazancı hesapla
  Future<Result<double>> getTotalEarnings() async {
    final shiftsResult = await getShifts();
    return shiftsResult.map((shifts) {
      return shifts.fold(0.0, (total, shift) => total + shift.totalEarnings);
    });
  }

  /// Toplam çalışma saatini hesapla
  Future<Result<double>> getTotalWorkingHours() async {
    final shiftsResult = await getShifts();
    return shiftsResult.map((shifts) {
      return shifts.fold(0.0, (total, shift) => total + shift.workingHours);
    });
  }
}
