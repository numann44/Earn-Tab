import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/utils/result.dart';
import '../../core/constants/app_strings.dart';
import '../../models/user.dart';
import 'base_repository.dart';

/// Kullanıcı profili verilerini yöneten repository
class UserRepository extends BaseRepository {
  UserRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : super(firestore: firestore, auth: auth);

  /// Kullanıcı profili stream'i
  Stream<UserProfile?> getUserProfileStream() {
    if (userId == null) {
      return Stream.value(null);
    }
    
    return userDocument.snapshots().map((snapshot) {
      if (snapshot.exists) {
        return UserProfile.fromJson(snapshot.data() as Map<String, dynamic>);
      }
      return null;
    });
  }

  /// Kullanıcı profilini getir
  Future<Result<UserProfile?>> getUserProfile() async {
    return safeCall(() async {
      final snapshot = await userDocument.get();
      if (snapshot.exists) {
        return UserProfile.fromJson(snapshot.data() as Map<String, dynamic>);
      }
      return null;
    });
  }

  /// Yeni kullanıcı profili oluştur
  Future<Result<void>> createUserProfile(UserProfile profile) async {
    return safeCall(() async {
      await firestore
          .collection(AppStrings.usersCollection)
          .doc(profile.uid)
          .set(profile.toJson());
    });
  }

  /// Kullanıcı profilini güncelle
  Future<Result<void>> updateUserProfile(UserProfile profile) async {
    return safeCall(() async {
      await userDocument.set(
        profile.toJson(),
        SetOptions(merge: true),
      );
    });
  }

  /// Profil fotoğrafını güncelle
  Future<Result<void>> updateProfilePhoto(String photoUrl) async {
    return safeCall(() async {
      await userDocument.update({
        'photoUrl': photoUrl,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    });
  }

  /// Profil alanını güncelle
  Future<Result<void>> updateProfileField(String field, dynamic value) async {
    return safeCall(() async {
      await userDocument.update({
        field: value,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    });
  }

  /// İş ekle
  Future<Result<void>> addJob(Job job) async {
    return safeCall(() async {
      final profileResult = await getUserProfile();
      if (profileResult.isFailure) {
        throw Exception('Could not get user profile');
      }

      final profile = profileResult.dataOrNull;
      if (profile == null) {
        throw Exception('User profile not found');
      }

      final updatedJobs = [...profile.jobs, job];
      final updatedProfile = profile.copyWith(
        jobs: updatedJobs,
        updatedAt: DateTime.now(),
      );

      await userDocument.set(updatedProfile.toJson(), SetOptions(merge: true));
    });
  }

  /// İş güncelle
  Future<Result<void>> updateJob(String jobId, Job updatedJob) async {
    return safeCall(() async {
      final profileResult = await getUserProfile();
      if (profileResult.isFailure) {
        throw Exception('Could not get user profile');
      }

      final profile = profileResult.dataOrNull;
      if (profile == null) {
        throw Exception('User profile not found');
      }

      final updatedJobs = profile.jobs
          .map((job) => job.id == jobId ? updatedJob : job)
          .toList();

      final updatedProfile = profile.copyWith(
        jobs: updatedJobs,
        updatedAt: DateTime.now(),
      );

      await userDocument.set(updatedProfile.toJson(), SetOptions(merge: true));
    });
  }

  /// İş sil
  Future<Result<void>> deleteJob(String jobId) async {
    return safeCall(() async {
      final profileResult = await getUserProfile();
      if (profileResult.isFailure) {
        throw Exception('Could not get user profile');
      }

      final profile = profileResult.dataOrNull;
      if (profile == null) {
        throw Exception('User profile not found');
      }

      final updatedJobs = profile.jobs.where((job) => job.id != jobId).toList();

      final updatedProfile = profile.copyWith(
        jobs: updatedJobs,
        updatedAt: DateTime.now(),
      );

      await userDocument.set(updatedProfile.toJson(), SetOptions(merge: true));
    });
  }

  /// Kullanıcı profilinin var olup olmadığını kontrol et
  Future<Result<bool>> checkProfileExists() async {
    return safeCall(() async {
      final snapshot = await userDocument.get();
      return snapshot.exists;
    });
  }

  /// Varsayılan profil oluştur (yoksa)
  Future<Result<UserProfile>> getOrCreateProfile({
    required String email,
    String? nickname,
  }) async {
    return safeCall(() async {
      final snapshot = await userDocument.get();
      
      if (snapshot.exists) {
        return UserProfile.fromJson(snapshot.data() as Map<String, dynamic>);
      }

      // Yeni profil oluştur
      final newProfile = UserProfile(
        uid: userId!,
        email: email,
        nickname: nickname ?? '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await userDocument.set(newProfile.toJson());
      return newProfile;
    });
  }
}
