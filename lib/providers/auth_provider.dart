import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../core/constants/app_strings.dart';
import '../models/onboarding_data.dart';
import '../models/user.dart';
import 'language_provider.dart';
import '../services/email_verification_service.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  static const int currentOnboardingVersion = 1;
  static const String _androidPackageName = 'com.earntab.app';
  static const String _iosBundleId = 'com.firstapp.earntab';
  // Web OAuth client (google-services.json client_type 3). Required as
  // `clientId` on web and as `serverClientId` on Android so Firebase can
  // verify the resulting ID token's audience — google_sign_in ^7.x does not
  // reliably infer either from the platform config files.
  static const String _googleWebClientId =
      '661414930340-i5vc828armoc80oeusjmgvl5r7tv91fu.apps.googleusercontent.com';
  static const String _appleServiceId = String.fromEnvironment(
    'APPLE_SERVICE_ID',
  );
  static const String _appleRedirectUri = String.fromEnvironment(
    'APPLE_REDIRECT_URI',
  );

  User? _user;
  UserProfile? _userProfile;
  StreamSubscription<User?>? _authSubscription;
  Future<void>? _googleSignInInit;
  bool _isLoading = false;
  bool _isResolvingAuth = true;
  bool _profileLoadFailed = false;
  String? _error;
  bool _lastVerificationEmailSent = false;
  Timer? _emailVerificationTimer;
  int _authStateGeneration = 0;

  User? get user => _user;
  UserProfile? get userProfile => _userProfile;
  bool get isLoading => _isLoading;
  bool get isResolvingAuth => _isResolvingAuth;
  bool get hasProfileLoadError =>
      _user != null && _userProfile == null && _profileLoadFailed;
  String? get error => _error;
  bool get isAuthenticated => _user != null;
  bool get isEmailVerified => _user?.emailVerified ?? false;
  bool get lastVerificationEmailSent => _lastVerificationEmailSent;
  bool get requiresOnboarding {
    final profile = _userProfile;
    if (_user == null || profile == null) return false;
    return profile.onboardingCompleted != true ||
        profile.onboardingVersion < currentOnboardingVersion;
  }

  List<String> get currentProviderIds =>
      _user?.providerData.map((provider) => provider.providerId).toList() ??
      const [];

  AuthProvider() {
    _googleSignInInit = _initializeGoogleSignIn();
    _authSubscription = _auth.authStateChanges().listen(
      _handleAuthStateChanged,
    );
  }

  /// Initializes the Google Sign-In SDK with the client IDs Firebase needs
  /// to verify the resulting ID token. Kicked off eagerly (so the first tap
  /// on "Continue with Google" doesn't have to wait on it), but if it fails
  /// the failure is caught here and `_googleSignInInit` is cleared so the
  /// next sign-in attempt retries instead of staying broken for the rest of
  /// the app session.
  Future<void> _initializeGoogleSignIn() {
    // `serverClientId` and `clientId` are mutually exclusive per-platform:
    // google_sign_in_web asserts serverClientId must be null on Web (it only
    // accepts `clientId`), while Android needs `serverClientId` (the Web
    // OAuth client) to get a Firebase-verifiable ID token.
    return _googleSignIn
        .initialize(
          clientId: kIsWeb ? _googleWebClientId : null,
          serverClientId: kIsWeb ? null : _googleWebClientId,
        )
        .catchError((Object error, StackTrace stackTrace) {
          debugPrint('GoogleSignIn.initialize failed: $error');
          _googleSignInInit = null;
          throw error;
        });
  }

  /// Awaited before any Google Sign-In call. Re-initializes on demand if a
  /// previous attempt failed, instead of replaying the same cached failure.
  Future<void> get _googleSignInReady =>
      _googleSignInInit ??= _initializeGoogleSignIn();

  Future<void> _handleAuthStateChanged(User? user) async {
    final generation = ++_authStateGeneration;
    _user = user;
    _profileLoadFailed = false;
    _isResolvingAuth = true;
    notifyListeners();

    if (user == null) {
      _userProfile = null;
      _stopEmailVerificationCheck();
      _isResolvingAuth = false;
      notifyListeners();
      return;
    }

    _startEmailVerificationCheck();
    await _loadUserProfile(user: user);

    if (generation != _authStateGeneration) return;
    _isResolvingAuth = false;
    notifyListeners();
  }

  bool get _isTurkish => LanguageProvider.currentLanguageCode == 'tr';

  String _trEn({required String tr, required String en}) {
    return _isTurkish ? tr : en;
  }

  Future<void> _applyAuthLanguage() async {
    try {
      await _auth.setLanguageCode(LanguageProvider.currentLanguageCode);
    } catch (e) {
      debugPrint('Auth language could not be applied: $e');
    }
  }

  ActionCodeSettings _buildActionCodeSettings() {
    return ActionCodeSettings(
      url: 'https://earntab.firebaseapp.com/',
      handleCodeInApp: true,
      iOSBundleId: _iosBundleId,
      androidPackageName: _androidPackageName,
      androidInstallApp: true,
      androidMinimumVersion: '12',
    );
  }

  Future<bool> _trySendVerificationEmail(User user) async {
    try {
      await _applyAuthLanguage();
      // Default Firebase verification email is the most reliable path.
      await user.sendEmailVerification();
      return true;
    } catch (defaultError) {
      debugPrint('Default verification email failed: $defaultError');
      try {
        await user.sendEmailVerification(_buildActionCodeSettings());
        return true;
      } catch (emailError) {
        debugPrint('Email verification could not be sent: $emailError');
        return false;
      }
    }
  }

  Future<void> reloadUserProfile() async {
    if (_user != null) {
      await _loadUserProfile(user: _user);
    }
  }

  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    required String nickname,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final createdUser = credential.user ?? _auth.currentUser;
      if (createdUser == null) {
        _error = _trEn(
          tr: 'Hesap olusturuldu ama kullanici oturumu alinamadi.',
          en: 'The account was created, but the user session could not be loaded.',
        );
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final now = DateTime.now();
      final userProfile = UserProfile(
        uid: createdUser.uid,
        email: email,
        nickname: nickname,
        displayName: createdUser.displayName,
        authProviders: _providerIdsForUser(createdUser),
        createdAt: now,
        updatedAt: now,
      );

      await _firestore
          .collection('users')
          .doc(createdUser.uid)
          .set(userProfile.toJson(), SetOptions(merge: true));

      // Account creation should still succeed even if email delivery fails.
      _lastVerificationEmailSent = await _trySendVerificationEmail(createdUser);

      _userProfile = userProfile;
      _error = _lastVerificationEmailSent
          ? null
          : _trEn(
              tr: 'Hesap acildi ama dogrulama emaili gonderilemedi. Profil ekranindan tekrar deneyebilirsin.',
              en: 'Your account was created, but the verification email could not be sent. You can try again from the profile screen.',
            );
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } on FirebaseException catch (e) {
      _error = _trEn(
        tr: 'Profil kaydedilemedi: ${e.message ?? e.code}',
        en: 'The profile could not be saved: ${e.message ?? e.code}',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = _trEn(
        tr: 'Bir hata olustu: $e',
        en: 'An unexpected error occurred: $e',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _auth.signInWithEmailAndPassword(email: email, password: password);

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = _trEn(
        tr: 'Bir hata olustu: $e',
        en: 'An unexpected error occurred: $e',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _googleSignInReady;
      if (!_googleSignIn.supportsAuthenticate()) {
        _error = _trEn(
          tr: 'Google hesap secici bu platformda kullanilamiyor.',
          en: 'The native Google account chooser is not available on this platform.',
        );
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final googleUser = await _googleSignIn.authenticate();
      final googleAuth = googleUser.authentication;
      if (googleAuth.idToken == null) {
        _error = _trEn(
          tr: 'Google girisi tamamlanamadi. Lutfen tekrar dene.',
          en: 'Google sign-in could not be completed. Please try again.',
        );
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );
      await _auth.signInWithCredential(credential);

      _isLoading = false;
      notifyListeners();
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.clientConfigurationError ||
          e.code == GoogleSignInExceptionCode.providerConfigurationError) {
        _error = _googleCertificateMessage();
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _error = e.code == GoogleSignInExceptionCode.canceled
          ? _trEn(
              tr: 'Google ile giris iptal edildi.',
              en: 'Google sign-in was canceled.',
            )
          : _trEn(
              tr: 'Google ile giris tamamlanamadi. Lutfen tekrar dene.',
              en: 'Google sign-in could not be completed. Please try again.',
            );
      _isLoading = false;
      notifyListeners();
      return false;
    } on PlatformException catch (e) {
      if (_isGoogleCertHashError(e)) {
        _error = _googleCertificateMessage();
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _error = _trEn(
        tr: 'Google ile giris tamamlanamadi. Lutfen tekrar dene.',
        en: 'Google sign-in could not be completed. Please try again.',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _error = _trEn(
        tr: 'Google ile giris sirasinda beklenmeyen bir hata olustu.',
        en: 'An unexpected error occurred during Google sign-in.',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithApple() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final rawNonce = _generateNonce();
      final nonce = _sha256ofString(rawNonce);
      final webAuthenticationOptions = _appleWebAuthenticationOptions();
      if (_needsAppleWebOptions && webAuthenticationOptions == null) {
        await _auth.signInWithProvider(
          AppleAuthProvider()
            ..addScope('email')
            ..addScope('name'),
        );
        _isLoading = false;
        notifyListeners();
        return true;
      }
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
        webAuthenticationOptions: webAuthenticationOptions,
      );

      final idToken = appleCredential.identityToken;
      if (idToken == null) {
        _error = _trEn(
          tr: 'Apple kimlik bilgisi alinamadi. Lutfen tekrar dene.',
          en: 'Apple credentials could not be read. Please try again.',
        );
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final oauthProvider = OAuthProvider('apple.com');
      final credential = oauthProvider.credential(
        idToken: idToken,
        rawNonce: rawNonce,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final nameParts = [
        appleCredential.givenName,
        appleCredential.familyName,
      ].where((part) => part?.isNotEmpty == true).join(' ');
      if (nameParts.isNotEmpty && userCredential.user?.displayName == null) {
        await userCredential.user?.updateDisplayName(nameParts);
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } on SignInWithAppleAuthorizationException catch (e) {
      _error = e.code == AuthorizationErrorCode.canceled
          ? _trEn(
              tr: 'Apple ile giris iptal edildi.',
              en: 'Apple sign-in was canceled.',
            )
          : _trEn(
              tr: 'Apple ile giris tamamlanamadi. Lutfen tekrar dene.',
              en: 'Apple sign-in could not be completed. Please try again.',
            );
      _isLoading = false;
      notifyListeners();
      return false;
    } on SignInWithAppleNotSupportedException {
      try {
        await _auth.signInWithProvider(
          AppleAuthProvider()
            ..addScope('email')
            ..addScope('name'),
        );
        _isLoading = false;
        notifyListeners();
        return true;
      } on FirebaseAuthException catch (fallbackError) {
        _error = _getErrorMessage(fallbackError.code);
        _isLoading = false;
        notifyListeners();
        return false;
      } catch (_) {
        _error = _trEn(
          tr: 'Apple ile giris bu cihazda kullanilamiyor veya Apple/Firebase yapilandirmasi eksik.',
          en: 'Apple sign-in is not available on this device or Apple/Firebase configuration is incomplete.',
        );
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = _trEn(
        tr: 'Apple ile giris sirasinda beklenmeyen bir hata olustu.',
        en: 'An unexpected error occurred during Apple sign-in.',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> linkCurrentUserWithGoogle() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return false;

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _googleSignInReady;
      if (!_googleSignIn.supportsAuthenticate()) {
        _error = _trEn(
          tr: 'Google hesap secici bu platformda kullanilamiyor.',
          en: 'The native Google account chooser is not available on this platform.',
        );
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final googleUser = await _googleSignIn.authenticate();
      final googleAuth = googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );
      await currentUser.linkWithCredential(credential);
      await _loadUserProfile(user: _auth.currentUser);

      _isLoading = false;
      notifyListeners();
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.clientConfigurationError ||
          e.code == GoogleSignInExceptionCode.providerConfigurationError) {
        _error = _googleCertificateMessage();
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _error = e.code == GoogleSignInExceptionCode.canceled
          ? _trEn(
              tr: 'Google ile baglama iptal edildi.',
              en: 'Google linking was canceled.',
            )
          : _trEn(
              tr: 'Google hesabi baglanamadi. Lutfen tekrar dene.',
              en: 'Google could not be connected. Please try again.',
            );
      _isLoading = false;
      notifyListeners();
      return false;
    } on PlatformException catch (e) {
      if (_isGoogleCertHashError(e)) {
        _error = _googleCertificateMessage();
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _error = _trEn(
        tr: 'Google hesabi baglanamadi. Lutfen tekrar dene.',
        en: 'Google could not be connected. Please try again.',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _error = _trEn(
        tr: 'Google hesabi baglanamadi. Lutfen tekrar dene.',
        en: 'Google could not be connected. Please try again.',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> linkCurrentUserWithApple() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return false;

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final rawNonce = _generateNonce();
      final nonce = _sha256ofString(rawNonce);
      final webAuthenticationOptions = _appleWebAuthenticationOptions();
      if (_needsAppleWebOptions && webAuthenticationOptions == null) {
        await currentUser.linkWithProvider(
          AppleAuthProvider()
            ..addScope('email')
            ..addScope('name'),
        );
        await _loadUserProfile(user: _auth.currentUser);
        _isLoading = false;
        notifyListeners();
        return true;
      }
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
        webAuthenticationOptions: webAuthenticationOptions,
      );
      final idToken = appleCredential.identityToken;
      if (idToken == null) {
        throw FirebaseAuthException(code: 'invalid-credential');
      }

      final credential = OAuthProvider(
        'apple.com',
      ).credential(idToken: idToken, rawNonce: rawNonce);
      await currentUser.linkWithCredential(credential);
      await _loadUserProfile(user: _auth.currentUser);

      _isLoading = false;
      notifyListeners();
      return true;
    } on SignInWithAppleAuthorizationException catch (e) {
      _error = e.code == AuthorizationErrorCode.canceled
          ? _trEn(
              tr: 'Apple ile baglama iptal edildi.',
              en: 'Apple linking was canceled.',
            )
          : _trEn(
              tr: 'Apple hesabi baglanamadi. Lutfen tekrar dene.',
              en: 'Apple could not be connected. Please try again.',
            );
      _isLoading = false;
      notifyListeners();
      return false;
    } on SignInWithAppleNotSupportedException {
      try {
        await currentUser.linkWithProvider(
          AppleAuthProvider()
            ..addScope('email')
            ..addScope('name'),
        );
        await _loadUserProfile(user: _auth.currentUser);
        _isLoading = false;
        notifyListeners();
        return true;
      } on FirebaseAuthException catch (fallbackError) {
        _error = _getErrorMessage(fallbackError.code);
        _isLoading = false;
        notifyListeners();
        return false;
      } catch (_) {
        _error = _trEn(
          tr: 'Apple hesabi baglanamadi. Apple/Firebase yapilandirmasini kontrol et.',
          en: 'Apple could not be connected. Check the Apple/Firebase configuration.',
        );
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _error = _trEn(
        tr: 'Apple hesabi baglanamadi. Lutfen tekrar dene.',
        en: 'Apple could not be connected. Please try again.',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _applyAuthLanguage();
      await _auth.sendPasswordResetEmail(email: email);

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = _trEn(
        tr: 'Sifre sifirlama e-postasi gonderilirken hata olustu: $e',
        en: 'An error occurred while sending the password reset email: $e',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _deleteCollectionDocs(CollectionReference collection) async {
    while (true) {
      final snapshot = await collection.limit(100).get();
      if (snapshot.docs.isEmpty) return;

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      if (snapshot.docs.length < 100) return;
    }
  }

  Future<void> _deleteUserData(String uid) async {
    final userDoc = _firestore.collection(AppStrings.usersCollection).doc(uid);

    await _deleteCollectionDocs(
      userDoc.collection(AppStrings.shiftsCollection),
    );
    await _deleteCollectionDocs(
      userDoc.collection(AppStrings.expensesCollection),
    );
    await _deleteCollectionDocs(
      userDoc.collection(AppStrings.earningGoalsCollection),
    );
    await _deleteCollectionDocs(
      userDoc.collection(AppStrings.expenseLimitsCollection),
    );

    while (true) {
      final statsSnapshot = await _firestore
          .collection('earnings_stats')
          .where('userId', isEqualTo: uid)
          .limit(100)
          .get();
      if (statsSnapshot.docs.isEmpty) break;

      final batch = _firestore.batch();
      for (final doc in statsSnapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      if (statsSnapshot.docs.length < 100) break;
    }

    await userDoc.delete();
  }

  Future<bool> deleteAccount(String currentPassword) async {
    if (_user == null || _user!.email == null) return false;

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final credential = EmailAuthProvider.credential(
        email: _user!.email!,
        password: currentPassword,
      );
      await _user!.reauthenticateWithCredential(credential);

      final uid = _user!.uid;
      await _deleteUserData(uid);
      await _user!.delete();

      _stopEmailVerificationCheck();
      _user = null;
      _userProfile = null;
      _isLoading = false;
      _error = null;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } on FirebaseException catch (e) {
      _error = _trEn(
        tr: 'Hesap silinirken veri temizleme hatasi olustu: ${e.message ?? e.code}',
        en: 'A data cleanup error occurred while deleting the account: ${e.message ?? e.code}',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = _trEn(
        tr: 'Hesap silinirken hata olustu: $e',
        en: 'An error occurred while deleting the account: $e',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _loadUserProfile({User? user}) async {
    final authUser = user ?? _user;
    if (authUser == null) return;

    try {
      final doc = await _firestore.collection('users').doc(authUser.uid).get();

      if (doc.exists) {
        final data = doc.data()!;
        _userProfile = UserProfile.fromJson({
          ...data,
          'uid': data['uid'] ?? authUser.uid,
          'email': data['email'] ?? authUser.email ?? '',
        });
        _profileLoadFailed = false;
        _error = null;
        notifyListeners();
        return;
      }

      final now = DateTime.now();
      final defaultProfile = UserProfile(
        uid: authUser.uid,
        email: authUser.email ?? '',
        nickname: _defaultNicknameForUser(authUser),
        displayName: authUser.displayName,
        photoUrl: authUser.photoURL,
        authProviders: _providerIdsForUser(authUser),
        createdAt: now,
        updatedAt: now,
      );

      await _firestore
          .collection('users')
          .doc(authUser.uid)
          .set(defaultProfile.toJson(), SetOptions(merge: true));

      _userProfile = defaultProfile;
      _profileLoadFailed = false;
      _error = null;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading user profile: $e');
      _profileLoadFailed = true;
      _error = _trEn(
        tr: 'Profil yuklenirken hata olustu: $e',
        en: 'An error occurred while loading the profile: $e',
      );
      notifyListeners();
    }
  }

  Future<bool> updateProfilePhoto(String photoUrl) async {
    if (_userProfile == null) return false;

    try {
      _isLoading = true;
      notifyListeners();

      final updatedProfile = _userProfile!.copyWith(
        photoUrl: photoUrl,
        updatedAt: DateTime.now(),
      );

      await _firestore.collection('users').doc(updatedProfile.uid).update({
        'photoUrl': photoUrl,
        'updatedAt': DateTime.now().toIso8601String(),
      });

      _userProfile = updatedProfile;
      _error = null;

      if (!kIsWeb) {
        await _loadUserProfile(user: _user);
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error updating profile photo: $e');
      _error = _trEn(
        tr: 'Profil fotografi guncellenirken hata olustu: $e',
        en: 'An error occurred while updating the profile photo: $e',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateUserProfile(UserProfile updatedProfile) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _firestore
          .collection('users')
          .doc(updatedProfile.uid)
          .set(updatedProfile.toJson(), SetOptions(merge: true));

      _userProfile = updatedProfile;
      _error = null;

      if (!kIsWeb) {
        await _loadUserProfile(user: _user);
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error updating profile: $e');
      _error = _trEn(
        tr: 'Profil guncellenirken hata olustu: $e',
        en: 'An error occurred while updating the profile: $e',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> completeOnboarding(OnboardingData data) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return false;

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final now = DateTime.now();
      final onboardingUpdate = <String, dynamic>{
        'state': data.state,
        'city': data.city,
        'mainJobType': data.mainJobType,
        'hourlyWage': data.hourlyWage,
        'weeklyHours': data.weeklyHours,
        'housingType': data.housingType,
        'savingsGoal': data.savingsGoal,
        'onboardingCompleted': true,
        'onboardingVersion': currentOnboardingVersion,
        'onboardingCompletedAt': now.toIso8601String(),
        'updatedAt': now.toIso8601String(),
      };

      if ((_userProfile?.nickname ?? '').trim().isEmpty) {
        onboardingUpdate['nickname'] = _defaultNicknameForUser(currentUser);
      }

      final updatedJobs = _jobsWithOnboardingSelection(data, now);
      if (updatedJobs != null) {
        onboardingUpdate['jobs'] = updatedJobs
            .map((job) => job.toJson())
            .toList();
      }

      final userDoc = _firestore
          .collection(AppStrings.usersCollection)
          .doc(currentUser.uid);
      final userSnapshot = await userDoc.get();
      final goalsCollection = userDoc.collection(
        AppStrings.earningGoalsCollection,
      );
      final existingGoalSnapshot = await goalsCollection.limit(1).get();
      final targetDate = _summerGoalTargetDate(now);
      final goalData = {
        'targetAmount': data.savingsGoal,
        'createdDate': Timestamp.fromDate(now),
        'targetDate': Timestamp.fromDate(targetDate),
      };

      final batch = _firestore.batch();
      if (userSnapshot.exists) {
        batch.update(userDoc, onboardingUpdate);
      } else {
        final createData = <String, dynamic>{
          'uid': currentUser.uid,
          'email': currentUser.email ?? '',
          'nickname': _defaultNicknameForUser(currentUser),
          'isPremium': false,
          'premiumActivatedAt': null,
          'lastRedeemedCodeHash': null,
          'createdAt': now.toIso8601String(),
          ...onboardingUpdate,
        };
        final displayName = currentUser.displayName;
        final photoUrl = currentUser.photoURL;
        if (displayName?.isNotEmpty == true) {
          createData['displayName'] = displayName;
        }
        if (photoUrl?.isNotEmpty == true) {
          createData['photoUrl'] = photoUrl;
        }

        batch.set(userDoc, createData);
      }

      if (existingGoalSnapshot.docs.isNotEmpty) {
        batch.update(existingGoalSnapshot.docs.first.reference, {
          'targetAmount': data.savingsGoal,
          'targetDate': Timestamp.fromDate(targetDate),
        });
      } else {
        batch.set(goalsCollection.doc('onboarding_goal'), goalData);
      }

      await batch.commit();
      await _loadUserProfile(user: currentUser);
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseException catch (e) {
      _error = _trEn(
        tr: 'Kurulum bilgileri kaydedilemedi: ${e.message ?? e.code}',
        en: 'Setup details could not be saved: ${e.message ?? e.code}',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = _trEn(
        tr: 'Kurulum tamamlanirken bir hata olustu.',
        en: 'An error occurred while completing setup.',
      );
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  List<Job>? _jobsWithOnboardingSelection(OnboardingData data, DateTime now) {
    final selectedJob = data.mainJobType.trim();
    if (selectedJob.isEmpty) return null;

    final existingJobs = List<Job>.from(_userProfile?.jobs ?? const []);
    final existingIndex = existingJobs.indexWhere(
      (job) => job.position.toLowerCase() == selectedJob.toLowerCase(),
    );

    if (existingIndex >= 0) {
      existingJobs[existingIndex] = existingJobs[existingIndex].copyWith(
        hourlyRate: data.hourlyWage,
        isActive: true,
      );
      return existingJobs;
    }

    if (existingJobs.length >= 5) return null;

    final normalizedId = selectedJob
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    return [
      ...existingJobs,
      Job(
        id: 'onboarding_${normalizedId}_${now.millisecondsSinceEpoch}',
        companyName: '',
        position: selectedJob,
        hourlyRate: data.hourlyWage,
        isActive: true,
        order: existingJobs.length,
      ),
    ];
  }

  DateTime _summerGoalTargetDate(DateTime now) {
    final thisYearTarget = DateTime(now.year, 9, 1);
    if (now.isBefore(thisYearTarget)) return thisYearTarget;
    return DateTime(now.year + 1, 9, 1);
  }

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
      _error = _trEn(
        tr: 'Is eklenirken hata olustu: $e',
        en: 'An error occurred while adding the job: $e',
      );
      return false;
    }
  }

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
      _error = _trEn(
        tr: 'Is guncellenirken hata olustu: $e',
        en: 'An error occurred while updating the job: $e',
      );
      return false;
    }
  }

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
      _error = _trEn(
        tr: 'Is silinirken hata olustu: $e',
        en: 'An error occurred while deleting the job: $e',
      );
      return false;
    }
  }

  Future<void> signOut() async {
    _stopEmailVerificationCheck();
    await _auth.signOut();
    _userProfile = null;
    notifyListeners();
  }

  void _startEmailVerificationCheck() {
    if (_user != null && !_user!.emailVerified) {
      _emailVerificationTimer?.cancel();
      _emailVerificationTimer = Timer.periodic(const Duration(seconds: 5), (
        timer,
      ) async {
        await checkEmailVerification();
        if (_user?.emailVerified == true) {
          timer.cancel();
        }
      });
    }
  }

  void _stopEmailVerificationCheck() {
    _emailVerificationTimer?.cancel();
    _emailVerificationTimer = null;
  }

  Future<void> checkEmailVerificationOnResume() async {
    if (_user != null) {
      await checkEmailVerification();
    }
  }

  Future<bool> resendEmailVerification() async {
    try {
      if (_user == null) return false;

      _lastVerificationEmailSent = await _trySendVerificationEmail(_user!);
      EmailVerificationService().initialize();
      _error = _lastVerificationEmailSent
          ? null
          : _trEn(
              tr: 'Dogrulama emaili gonderilemedi. Firebase e-posta ayarlarini kontrol et.',
              en: 'The verification email could not be sent. Please check your Firebase email settings.',
            );
      notifyListeners();
      return _lastVerificationEmailSent;
    } catch (e) {
      _error = _trEn(
        tr: 'E-posta dogrulama gonderilirken hata olustu: $e',
        en: 'An error occurred while sending the verification email: $e',
      );
      notifyListeners();
      return false;
    }
  }

  Future<bool> checkEmailVerification() async {
    try {
      if (_user == null) return false;

      await _user!.reload();

      final refreshedUser = _auth.currentUser;
      if (refreshedUser != null) {
        final wasVerified = _user?.emailVerified ?? false;
        _user = refreshedUser;

        if (!wasVerified && refreshedUser.emailVerified) {
          _stopEmailVerificationCheck();
        }

        _error = null;
        notifyListeners();
        return refreshedUser.emailVerified;
      }

      return false;
    } catch (e) {
      debugPrint('Email verification check error: $e');
      _error = _trEn(
        tr: 'E-posta dogrulama kontrolunde hata olustu: $e',
        en: 'An error occurred while checking email verification: $e',
      );
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateEmail(String newEmail, String currentPassword) async {
    if (_user == null) return false;

    try {
      final credential = EmailAuthProvider.credential(
        email: _user!.email!,
        password: currentPassword,
      );
      await _user!.reauthenticateWithCredential(credential);

      // Preserve the existing immediate-change flow; verification-first migration
      // also requires changes to profile synchronization and confirmation UI.
      // ignore: deprecated_member_use
      await _user!.updateEmail(newEmail);

      if (_userProfile != null) {
        final updatedProfile = _userProfile!.copyWith(
          email: newEmail,
          updatedAt: DateTime.now(),
        );
        await updateUserProfile(updatedProfile);
      }

      _lastVerificationEmailSent = await _trySendVerificationEmail(_user!);
      _error = _lastVerificationEmailSent
          ? null
          : _trEn(
              tr: 'E-posta guncellendi ama dogrulama e-postasi gonderilemedi.',
              en: 'The email was updated, but the verification email could not be sent.',
            );
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _error = _trEn(
        tr: 'E-posta guncellenirken hata olustu: $e',
        en: 'An error occurred while updating the email: $e',
      );
      notifyListeners();
      return false;
    }
  }

  Future<bool> updatePassword(
    String currentPassword,
    String newPassword,
  ) async {
    if (_user == null) return false;

    try {
      final credential = EmailAuthProvider.credential(
        email: _user!.email!,
        password: currentPassword,
      );
      await _user!.reauthenticateWithCredential(credential);
      await _user!.updatePassword(newPassword);

      _error = null;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _error = _trEn(
        tr: 'Sifre guncellenirken hata olustu: $e',
        en: 'An error occurred while updating the password: $e',
      );
      notifyListeners();
      return false;
    }
  }

  List<String> _providerIdsForUser(User user) {
    final providers = user.providerData
        .map((provider) => provider.providerId)
        .where((providerId) => providerId.isNotEmpty)
        .toSet()
        .toList();
    if (providers.isEmpty && user.email?.isNotEmpty == true) {
      providers.add(EmailAuthProvider.PROVIDER_ID);
    }
    providers.sort();
    return providers;
  }

  String _defaultNicknameForUser(User user) {
    final displayName = user.displayName?.trim();
    if (displayName != null && displayName.isNotEmpty) return displayName;
    final email = user.email?.trim();
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }
    return 'EarnTab User';
  }

  String _generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }

  String _sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  bool get _needsAppleWebOptions =>
      kIsWeb || defaultTargetPlatform == TargetPlatform.android;

  WebAuthenticationOptions? _appleWebAuthenticationOptions() {
    if (!_needsAppleWebOptions) return null;
    if (_appleServiceId.isEmpty || _appleRedirectUri.isEmpty) return null;
    return WebAuthenticationOptions(
      clientId: _appleServiceId,
      redirectUri: Uri.parse(_appleRedirectUri),
    );
  }

  bool _isGoogleCertHashError(PlatformException error) {
    final message = [
      error.code,
      error.message,
      error.details?.toString(),
    ].whereType<String>().join(' ').toLowerCase();
    return message.contains('invalid_cert_hash') ||
        message.contains('invalid cert hash') ||
        message.contains('certificate') && message.contains('hash');
  }

  String _googleCertificateMessage() {
    return _trEn(
      tr: 'Google girisi icin Android sertifika parmak izi Firebase\'de eksik. Firebase Console > Project settings > Android app com.earntab.app altina debug/release SHA-1 ve SHA-256 ekleyip yeni google-services.json indir.',
      en: 'Google sign-in needs the Android certificate fingerprints in Firebase. Add the debug/release SHA-1 and SHA-256 under Firebase Console > Project settings > Android app com.earntab.app, then download a fresh google-services.json.',
    );
  }

  String _getErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return _trEn(
          tr: 'Bu e-posta ile bir hesap bulunamadi.',
          en: 'No account was found with this email address.',
        );
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return _trEn(
          tr: 'E-posta veya sifre hatali.',
          en: 'The email or password is incorrect.',
        );
      case 'email-already-in-use':
        return _trEn(
          tr: 'Bu e-posta adresi zaten kullaniliyor.',
          en: 'This email address is already in use.',
        );
      case 'invalid-email':
        return _trEn(
          tr: 'Gecersiz e-posta adresi.',
          en: 'The email address is invalid.',
        );
      case 'weak-password':
        return _trEn(tr: 'Sifre cok zayif.', en: 'The password is too weak.');
      case 'operation-not-allowed':
        return _trEn(
          tr: 'Bu giris yontemi su anda etkin degil.',
          en: 'This sign-in method is not enabled right now.',
        );
      case 'too-many-requests':
        return _trEn(
          tr: 'Cok fazla deneme yapildi. Lutfen daha sonra tekrar dene.',
          en: 'Too many attempts were made. Please try again later.',
        );
      case 'network-request-failed':
        return _trEn(
          tr: 'Ag baglantisi kurulamadigi icin islem tamamlanamadi.',
          en: 'The request could not be completed because of a network issue.',
        );
      case 'account-exists-with-different-credential':
        return _trEn(
          tr: 'Bu e-posta ile zaten bir hesap var. Lutfen once e-posta ve sifrenle giris yap. Sonra Google veya Apple hesabini profilinden baglayabilirsin.',
          en: 'An account already exists with this email. Please sign in using your email and password first. After logging in, you can connect Google or Apple from your profile.',
        );
      case 'credential-already-in-use':
        return _trEn(
          tr: 'Bu giris yontemi baska bir hesapla zaten bagli.',
          en: 'This sign-in method is already connected to another account.',
        );
      case 'provider-already-linked':
        return _trEn(
          tr: 'Bu giris yontemi hesabina zaten bagli.',
          en: 'This sign-in method is already connected to your account.',
        );
      case 'user-disabled':
        return _trEn(
          tr: 'Bu hesap devre disi birakilmis.',
          en: 'This account has been disabled.',
        );
      case 'requires-recent-login':
        return _trEn(
          tr: 'Guvenlik nedeniyle lutfen tekrar giris yapip yeniden dene.',
          en: 'For security reasons, please sign in again and retry.',
        );
      default:
        return _trEn(
          tr: 'Bir hata olustu: $code',
          en: 'An unexpected error occurred: $code',
        );
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _stopEmailVerificationCheck();
    super.dispose();
  }
}
