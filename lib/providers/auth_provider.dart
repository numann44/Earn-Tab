import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../models/user.dart';
import '../services/email_verification_service.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  User? _user;
  UserProfile? _userProfile;
  bool _isLoading = false;
  String? _error;
  Timer? _emailVerificationTimer;

  User? get user => _user;
  UserProfile? get userProfile => _userProfile;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;

  AuthProvider() {
    _auth.authStateChanges().listen((User? user) {
      _user = user;
      if (user != null) {
        _loadUserProfile();
        // iOS için email doğrulama kontrolü başlat
        _startEmailVerificationCheck();
      } else {
        _userProfile = null;
        _stopEmailVerificationCheck();
      }
      notifyListeners();
    });
  }
  
  // Profili manuel olarak yükleme metodu
  Future<void> reloadUserProfile() async {
    if (_user != null) {
      await _loadUserProfile();
    }
  }

  // Email ile kayıt olma
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    required String nickname,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Firebase Auth ile kullanıcı oluştur
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user != null) {
        // Email doğrulama gönder - iOS için özel konfigürasyon
        final actionCodeSettings = ActionCodeSettings(
          url: 'https://earntab.firebaseapp.com/', // Firebase hosting URL'iniz
          handleCodeInApp: true,
          iOSBundleId: 'com.earntab.app', // iOS bundle ID'niz
          androidPackageName: 'com.earntab.app', // Android package name'iniz
          androidInstallApp: true,
          androidMinimumVersion: '12',
        );
        
        await credential.user!.sendEmailVerification(actionCodeSettings);

        // Firestore'da kullanıcı profili oluştur
        final userProfile = UserProfile(
          uid: credential.user!.uid,
          email: email,
          nickname: nickname,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        await _firestore
            .collection('users')
            .doc(credential.user!.uid)
            .set(userProfile.toJson());

        _userProfile = userProfile;
        _isLoading = false;
        notifyListeners();
        return true;
      }
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Bir hata oluştu: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
    return false;
  }

  // Email ile giriş yapma
  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Bir hata oluştu: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Şifre sıfırlama emaili gönder
  Future<bool> sendPasswordResetEmail(String email) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _auth.sendPasswordResetEmail(email: email);

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Kullanıcı profilini yükle
  Future<void> _loadUserProfile() async {
    if (_user == null) return;

    try {
      debugPrint('Loading user profile for: ${_user!.uid}');
      
      final doc = await _firestore
          .collection('users')
          .doc(_user!.uid)
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        debugPrint('User profile data: $data');
        _userProfile = UserProfile.fromJson(data);
        debugPrint('User profile loaded: ${_userProfile?.nickname}, ${_userProfile?.state}, ${_userProfile?.city}, ${_userProfile?.company}');
        notifyListeners();
      } else {
        debugPrint('User profile document does not exist');
        // Eğer profil yoksa, varsayılan bir profil oluştur
        final defaultProfile = UserProfile(
          uid: _user!.uid,
          email: _user!.email ?? '',
          nickname: '',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        await _firestore
            .collection('users')
            .doc(_user!.uid)
            .set(defaultProfile.toJson());
        _userProfile = defaultProfile;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading user profile: $e');
      _error = 'Profil yüklenirken hata oluştu: $e';
      notifyListeners();
    }
  }

  // Profil fotoğrafını güncelle
  Future<bool> updateProfilePhoto(String photoUrl) async {
    if (_userProfile == null) return false;

    try {
      _isLoading = true;
      notifyListeners();

      final updatedProfile = _userProfile!.copyWith(
        photoUrl: photoUrl,
        updatedAt: DateTime.now(),
      );

      debugPrint('Updating profile photo: $photoUrl');

      final docRef = _firestore.collection('users').doc(updatedProfile.uid);

      await docRef.update({
        'photoUrl': photoUrl,
        'updatedAt': DateTime.now().toIso8601String(),
      });

      _userProfile = updatedProfile;

      if (!kIsWeb) {
        await _loadUserProfile();
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error updating profile photo: $e');
      _error = 'Profil fotoğrafı güncellenirken hata oluştu: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Kullanıcı profilini güncelle
  Future<bool> updateUserProfile(UserProfile updatedProfile) async {
    try {
      _isLoading = true;
      notifyListeners();

      debugPrint('Updating user profile: (updatedProfile.toJson())');
      
      // Mobilde offline olduğunda sorun yaşamamak için
      // her zaman set kullanıyoruz (merge: true ile)
      final docRef = _firestore.collection('users').doc(updatedProfile.uid);
      
      await docRef.set(
        updatedProfile.toJson(),
        SetOptions(merge: true), // Bu önemli: mevcut veriyi korur, sadece değişenleri günceller
      );

      _userProfile = updatedProfile;
      debugPrint('Profile updated successfully');
      
      // Mobilde veriyi zorla yeniden yükle
      if (!kIsWeb) {
        await _loadUserProfile();
      }
      
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error updating profile: $e');
      _error = 'Profil güncellenirken hata oluştu: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // İş ekle
  Future<bool> addJob(Job job) async {
    if (_userProfile == null) return false;

    try {
      final updatedJobs = [..._userProfile!.jobs, job];
      final updatedProfile = _userProfile!.copyWith(
        jobs: updatedJobs,
        updatedAt: DateTime.now(),
      );

      return await updateUserProfile(updatedProfile);
    } catch (e) {
      _error = 'İş eklenirken hata oluştu: $e';
      return false;
    }
  }

  // İş güncelle
  Future<bool> updateJob(String jobId, Job updatedJob) async {
    if (_userProfile == null) return false;

    try {
      final updatedJobs = _userProfile!.jobs
          .map((job) => job.id == jobId ? updatedJob : job)
          .toList();

      final updatedProfile = _userProfile!.copyWith(
        jobs: updatedJobs,
        updatedAt: DateTime.now(),
      );

      return await updateUserProfile(updatedProfile);
    } catch (e) {
      _error = 'İş güncellenirken hata oluştu: $e';
      return false;
    }
  }

  // İş sil
  Future<bool> deleteJob(String jobId) async {
    if (_userProfile == null) return false;

    try {
      final updatedJobs = _userProfile!.jobs
          .where((job) => job.id != jobId)
          .toList();

      final updatedProfile = _userProfile!.copyWith(
        jobs: updatedJobs,
        updatedAt: DateTime.now(),
      );

      return await updateUserProfile(updatedProfile);
    } catch (e) {
      _error = 'İş silinirken hata oluştu: $e';
      return false;
    }
  }

  // Çıkış yap
  Future<void> signOut() async {
    _stopEmailVerificationCheck();
    await _auth.signOut();
    _userProfile = null;
    notifyListeners();
  }

  // iOS için özellikle önemli - Email doğrulama kontrolü başlat
  void _startEmailVerificationCheck() {
    if (_user != null && !_user!.emailVerified) {
      _emailVerificationTimer?.cancel();
      _emailVerificationTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
        await checkEmailVerification();
        if (_user?.emailVerified == true) {
          timer.cancel();
        }
      });
    }
  }

  // Email doğrulama kontrolünü durdur
  void _stopEmailVerificationCheck() {
    _emailVerificationTimer?.cancel();
    _emailVerificationTimer = null;
  }

  // Uygulama foreground'a geldiğinde email durumunu kontrol et
  Future<void> checkEmailVerificationOnResume() async {
    if (_user != null) {
      await checkEmailVerification();
    }
  }

  // Email doğrulama durumunu kontrol et
  bool get isEmailVerified => _user?.emailVerified ?? false;

  // Email doğrulama yeniden gönder
  Future<bool> resendEmailVerification() async {
    try {
      if (_user == null) return false;
      
      // iOS için özel ActionCodeSettings
      final actionCodeSettings = ActionCodeSettings(
        url: 'https://earntab.firebaseapp.com/',
        handleCodeInApp: true,
        iOSBundleId: 'com.earntab.app',
        androidPackageName: 'com.earntab.app',
        androidInstallApp: true,
        androidMinimumVersion: '12',
      );
      
      await _user!.sendEmailVerification(actionCodeSettings);
      // iOS için email verification service'ini başlat
      EmailVerificationService().initialize();
      return true;
    } catch (e) {
      _error = 'Email doğrulama gönderilirken hata oluştu: $e';
      return false;
    }
  }

  // Email doğrulama durumunu yenile (iOS için özellikle önemli)
  Future<bool> checkEmailVerification() async {
    try {
      if (_user == null) return false;
      
      // User'ı yenile - iOS'ta özellikle önemli
      await _user!.reload();
      
      // Auth instance'dan güncel user'ı al
      final refreshedUser = _auth.currentUser;
      if (refreshedUser != null) {
        final wasVerified = _user?.emailVerified ?? false;
        _user = refreshedUser;
        
        // Email doğrulama durumu değiştiyse timer'ı durdur
        if (!wasVerified && refreshedUser.emailVerified) {
          _stopEmailVerificationCheck();
        }
        
        notifyListeners();
        return refreshedUser.emailVerified;
      }
      
      return false;
    } catch (e) {
      debugPrint('Email doğrulama kontrolü sırasında hata: $e');
      _error = 'Email doğrulama kontrolü sırasında hata: $e';
      return false;
    }
  }

  // Email güncelle
  Future<bool> updateEmail(String newEmail, String currentPassword) async {
    if (_user == null) return false;

    try {
      // Önce yeniden kimlik doğrulama yap
      final credential = EmailAuthProvider.credential(
        email: _user!.email!,
        password: currentPassword,
      );
      await _user!.reauthenticateWithCredential(credential);
      
      // Email güncelle
      await _user!.updateEmail(newEmail);
      
      // Firestore'da da güncelle
      if (_userProfile != null) {
        final updatedProfile = _userProfile!.copyWith(
          email: newEmail,
          updatedAt: DateTime.now(),
        );
        await updateUserProfile(updatedProfile);
      }
      
      // Yeni email için doğrulama gönder
      final actionCodeSettings = ActionCodeSettings(
        url: 'https://earntab.firebaseapp.com/',
        handleCodeInApp: true,
        iOSBundleId: 'com.earntab.app',
        androidPackageName: 'com.earntab.app',
        androidInstallApp: true,
        androidMinimumVersion: '12',
      );
      await _user!.sendEmailVerification(actionCodeSettings);
      
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      return false;
    } catch (e) {
      _error = 'While updating email: $e';
      return false;
    }
  }

  // Şifre güncelle
  Future<bool> updatePassword(String currentPassword, String newPassword) async {
    if (_user == null) return false;

    try {
      // Önce yeniden kimlik doğrulama yap
      final credential = EmailAuthProvider.credential(
        email: _user!.email!,
        password: currentPassword,
      );
      await _user!.reauthenticateWithCredential(credential);
      
      // Şifre güncelle
      await _user!.updatePassword(newPassword);
      
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      return false;
    } catch (e) {
      _error = 'An error occurred while updating the password: $e';
      return false;
    }
  }

  // Translate error messages to Turkish
  String _getErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'User not found.';
      case 'wrong-password':
        return 'Wrong password.';
      case 'email-already-in-use':
        return 'This email is already in use.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'weak-password':
        return 'Weak password.';
      case 'operation-not-allowed':
        return 'This operation is not allowed at the moment.';
      case 'too-many-requests':
        return 'You have made too many attempts. Please try again later.';
      default:
        return 'An error occurred: $code';
    }
  }
}
