import 'package:flutter/foundation.dart';
import '../core/di/injection.dart';
import '../data/repositories/repositories.dart';
import '../models/user.dart';

/// Earnings Stats Sync Service
/// 
/// Shift ekleme/güncelleme işlemlerinden sonra çağrılarak
/// kullanıcının aylık istatistiklerini günceller.
class EarningsStatsSyncService {
  EarningsStatsSyncService._();
  
  /// Singleton instance
  static final EarningsStatsSyncService instance = EarningsStatsSyncService._();

  /// Kullanıcının aylık istatistiklerini senkronize et
  /// 
  /// Bu metod shift eklendikten/güncellendikten sonra çağrılmalı.
  /// [forMonth] parametresi verilmezse, mevcut ay kullanılır.
  Future<void> syncMonthlyStats({
    required UserProfile userProfile,
    DateTime? forMonth,
  }) async {
    try {
      final targetMonth = forMonth ?? DateTime.now();
      
      // Ayın başlangıç ve bitiş tarihlerini hesapla
      final startOfMonth = DateTime(targetMonth.year, targetMonth.month, 1);
      final endOfMonth = DateTime(targetMonth.year, targetMonth.month + 1, 0);
      
      // O ayki shift'leri getir
      final shiftsResult = await DI.shiftRepository.getShiftsByDateRange(
        startDate: startOfMonth,
        endDate: endOfMonth,
      );
      
      if (shiftsResult.isFailure) {
        debugPrint('EarningsStatsSyncService: Failed to get shifts: ${shiftsResult.errorMessage}');
        return;
      }
      
      final monthlyShifts = shiftsResult.dataOrNull ?? [];
      
      // İstatistikleri güncelle
      final statsResult = await DI.earningsStatsRepository.updateMonthlyStats(
        userProfile: userProfile,
        monthlyShifts: monthlyShifts,
        forMonth: startOfMonth,
      );
      
      if (statsResult.isFailure) {
        debugPrint('EarningsStatsSyncService: Failed to update stats: ${statsResult.errorMessage}');
      } else {
        debugPrint('EarningsStatsSyncService: Stats synced for ${targetMonth.year}-${targetMonth.month}');
      }
    } catch (e) {
      debugPrint('EarningsStatsSyncService: Error syncing stats: $e');
    }
  }

  /// Belirli bir shift'in ait olduğu ayın istatistiklerini senkronize et
  Future<void> syncStatsForShiftDate({
    required UserProfile userProfile,
    required DateTime shiftDate,
  }) async {
    await syncMonthlyStats(
      userProfile: userProfile,
      forMonth: shiftDate,
    );
  }
}
