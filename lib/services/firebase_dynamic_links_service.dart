import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';

class EmailVerificationService {
  static final EmailVerificationService _instance =
      EmailVerificationService._internal();
  factory EmailVerificationService() => _instance;
  EmailVerificationService._internal();

  Timer? _verificationCheckTimer;
  bool _isListening = false;

  /// Initialize email verification monitoring
  void initialize() {
    if (!_isListening) {
      _isListening = true;
      _startPeriodicCheck();
    }
  }

  /// Start periodic email verification check for iOS compatibility
  void _startPeriodicCheck() {
    _verificationCheckTimer?.cancel();
    _verificationCheckTimer = Timer.periodic(const Duration(seconds: 10), (
      timer,
    ) async {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && !user.emailVerified) {
        try {
          await user.reload();
          final refreshedUser = FirebaseAuth.instance.currentUser;
          if (refreshedUser?.emailVerified == true) {
            debugPrint('Email verification detected via periodic check');
            timer.cancel();
          }
        } catch (e) {
          debugPrint('Error during periodic email verification check: $e');
        }
      } else {
        timer.cancel();
      }
    });
  }

  /// Stop email verification monitoring
  void dispose() {
    _verificationCheckTimer?.cancel();
    _verificationCheckTimer = null;
    _isListening = false;
  }

  /// Check email verification status immediately
  Future<bool> checkEmailVerificationStatus() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;

      await user.reload();
      final refreshedUser = FirebaseAuth.instance.currentUser;
      return refreshedUser?.emailVerified ?? false;
    } catch (e) {
      debugPrint('Error checking email verification status: $e');
      return false;
    }
  }

  /// Resend email verification
  Future<bool> resendEmailVerification() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;

      await user.sendEmailVerification();
      debugPrint('Email verification sent successfully');
      return true;
    } catch (e) {
      debugPrint('Error resending email verification: $e');
      return false;
    }
  }
}
