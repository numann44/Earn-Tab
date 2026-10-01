import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';

class EmailVerificationService {
  static final EmailVerificationService _instance =
      EmailVerificationService._internal();
  factory EmailVerificationService() => _instance;
  EmailVerificationService._internal();

  Timer? _verificationTimer;

  /// Initialize email verification monitoring for iOS
  void initialize() {
    try {
      _startEmailVerificationMonitoring();
    } catch (e) {
      debugPrint('Error initializing Email Verification Service: $e');
    }
  }

  /// Start periodic email verification monitoring
  void _startEmailVerificationMonitoring() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && !user.emailVerified) {
      _verificationTimer?.cancel();
      _verificationTimer = Timer.periodic(const Duration(seconds: 10), (
        timer,
      ) async {
        await _checkEmailVerification();

        // Stop monitoring if email is verified
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser?.emailVerified == true) {
          timer.cancel();
          debugPrint('Email verification monitoring stopped - email verified');
        }
      });
      debugPrint('Email verification monitoring started');
    }
  }

  /// Check email verification status
  Future<void> _checkEmailVerification() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await user.reload();
      }
    } catch (e) {
      debugPrint('Error checking email verification: $e');
    }
  }

  /// Stop email verification monitoring
  void dispose() {
    _verificationTimer?.cancel();
    _verificationTimer = null;
  }
}
