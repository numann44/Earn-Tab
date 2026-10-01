import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/result.dart';
import '../../core/constants/app_strings.dart';
import '../../models/earnings_stats.dart';
import '../../models/shift.dart';
import '../../models/user.dart';
import 'base_repository.dart';

/// Kazanç istatistiklerini yöneten repository
///
/// Bu repository, kullanıcıların aylık kazanç verilerini
/// ana seviye koleksiyonuna kaydetmek için kullanılır.
/// Admin panel/web sitesi için sorgulanabilir veri sağlar.
class EarningsStatsRepository extends BaseRepository {
  EarningsStatsRepository({super.firestore, super.auth});

  /// Ana seviye earnings_stats koleksiyonu (tüm kullanıcılar için sorgulanabilir)
  CollectionReference get _statsCollection =>
      firestore.collection(AppStrings.earningsStatsCollection);

  /// Kullanıcının aylık istatistiklerini güncelle
  ///
  /// Bu metod shift eklendiğinde/güncellendiğinde çağrılır.
  /// Kullanıcının o ayki tüm shift'lerini hesaplar ve earnings_stats'a yazar.
  Future<Result<void>> updateMonthlyStats({
    required UserProfile userProfile,
    required List<Shift> monthlyShifts,
    required DateTime forMonth,
  }) async {
    return safeCall(() async {
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Eyalet ve şehir kontrolü
      final state = userProfile.state ?? 'Unknown';
      final city = userProfile.city ?? 'Unknown';

      // Sadece onaylanmış (planned olmayan) shift'leri hesapla
      final confirmedShifts = monthlyShifts
          .where((s) => !s.isPlannedShift)
          .toList();

      // Toplam kazanç ve saat hesapla (tüm işler dahil)
      final totalEarnings = confirmedShifts.fold(
        0.0,
        (total, shift) => total + shift.totalEarnings,
      );
      final totalHours = confirmedShifts.fold(
        0.0,
        (total, shift) => total + shift.workingHours,
      );
      final shiftCount = confirmedShifts.length;
      final avgRate = totalHours > 0 ? totalEarnings / totalHours : 0.0;

      // Ay formatı: "2026-02"
      final monthStr =
          '${forMonth.year}-${forMonth.month.toString().padLeft(2, '0')}';

      // Genel (tüm işler) istatistik dokümanı: userId_month (benzersiz)
      final overallDocId = '${userId}_$monthStr';
      final overallData = {
        'userId': userId,
        'state': state,
        'city': city,
        'jobId': null,
        // Bir kullanıcı birden fazla işe sahip olabileceği için tek bir
        // jobTitle tahmini yapmıyoruz; iş bazlı kırılım için ayrı
        // dokümanlar yazılıyor (aşağıya bakınız).
        'jobTitle': null,
        'month': monthStr,
        'year': forMonth.year,
        'monthNumber': forMonth.month,
        'totalEarnings': totalEarnings,
        'totalHours': totalHours,
        'shiftCount': shiftCount,
        'averageHourlyRate': avgRate,
        'updatedAt': DateTime.now().toIso8601String(),
      };

      await _statsCollection
          .doc(overallDocId)
          .set(overallData, SetOptions(merge: true));

      // İş bazlı kırılım: shift'leri jobId'ye göre grupla (jobId olmayanlar
      // kırılıma dahil edilmez)
      final Map<String, List<Shift>> shiftsByJob = {};
      for (final shift in confirmedShifts) {
        final jobId = shift.jobId;
        if (jobId == null) continue;
        shiftsByJob.putIfAbsent(jobId, () => []).add(shift);
      }

      for (final entry in shiftsByJob.entries) {
        final jobId = entry.key;
        final jobShifts = entry.value;
        final jobEarnings = jobShifts.fold(
          0.0,
          (total, shift) => total + shift.totalEarnings,
        );
        final jobHours = jobShifts.fold(
          0.0,
          (total, shift) => total + shift.workingHours,
        );
        final jobAvgRate = jobHours > 0 ? jobEarnings / jobHours : 0.0;
        final jobTitle = jobShifts.first.jobTitle;

        final jobDocId = '${userId}_${jobId}_$monthStr';
        final jobData = {
          'userId': userId,
          'state': state,
          'city': city,
          'jobId': jobId,
          'jobTitle': jobTitle,
          'month': monthStr,
          'year': forMonth.year,
          'monthNumber': forMonth.month,
          'totalEarnings': jobEarnings,
          'totalHours': jobHours,
          'shiftCount': jobShifts.length,
          'averageHourlyRate': jobAvgRate,
          'updatedAt': DateTime.now().toIso8601String(),
        };

        await _statsCollection
            .doc(jobDocId)
            .set(jobData, SetOptions(merge: true));
      }

      // Bu ay için artık shift'i kalmayan iş dokümanlarını temizle (ör. son
      // shift başka bir işe taşındıysa eski dokümanda veri kalmasın)
      final existingJobDocs = await _statsCollection
          .where('userId', isEqualTo: userId)
          .where('month', isEqualTo: monthStr)
          .get();

      for (final doc in existingJobDocs.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final existingJobId = data['jobId'] as String?;
        if (existingJobId != null && !shiftsByJob.containsKey(existingJobId)) {
          await doc.reference.delete();
        }
      }
    });
  }

  /// Kullanıcının istatistiklerini sil (hesap silindiğinde)
  Future<Result<void>> deleteUserStats() async {
    return safeCall(() async {
      if (userId == null) return;

      final snapshot = await _statsCollection
          .where('userId', isEqualTo: userId)
          .get();

      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }
    });
  }

  /// Eyalet bazlı istatistikleri getir (admin için)
  Future<Result<List<EarningsStats>>> getStatsByState(String state) async {
    return safeCall(() async {
      final snapshot = await _statsCollection
          .where('state', isEqualTo: state)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return EarningsStats.fromJson(data);
      }).toList();
    });
  }

  /// Şehir bazlı istatistikleri getir (admin için)
  Future<Result<List<EarningsStats>>> getStatsByCity(
    String state,
    String city,
  ) async {
    return safeCall(() async {
      final snapshot = await _statsCollection
          .where('state', isEqualTo: state)
          .where('city', isEqualTo: city)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return EarningsStats.fromJson(data);
      }).toList();
    });
  }

  /// Belirli ay için eyalet ortalaması hesapla (admin için)
  Future<Result<Map<String, dynamic>>> getStateAverageForMonth(
    String state,
    String month,
  ) async {
    return safeCall(() async {
      final snapshot = await _statsCollection
          .where('state', isEqualTo: state)
          .where('month', isEqualTo: month)
          .get();

      if (snapshot.docs.isEmpty) {
        return {
          'state': state,
          'month': month,
          'userCount': 0,
          'averageEarnings': 0.0,
          'averageHours': 0.0,
          'averageHourlyRate': 0.0,
        };
      }

      double totalEarnings = 0;
      double totalHours = 0;
      int userCount = snapshot.docs.length;

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        totalEarnings += (data['totalEarnings'] ?? 0).toDouble();
        totalHours += (data['totalHours'] ?? 0).toDouble();
      }

      return {
        'state': state,
        'month': month,
        'userCount': userCount,
        'averageEarnings': totalEarnings / userCount,
        'averageHours': totalHours / userCount,
        'averageHourlyRate': totalHours > 0 ? totalEarnings / totalHours : 0.0,
      };
    });
  }
}
