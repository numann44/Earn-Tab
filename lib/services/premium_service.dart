import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Premium Service - Manages premium subscription status (account-based)
/// Premium expires 30 days after activation
/// 
/// SECURITY: Premium codes are stored in Firestore (premium_codes collection)
/// and validated using SHA-256 hashes. This prevents code leakage from APK decompilation.
class PremiumService extends ChangeNotifier {
  static const int _premiumDurationDays = 30;
  static const int _warningDaysBeforeExpiration = 3;
  
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  bool _isPremium = false;
  bool _isLoading = true;
  DateTime? _premiumActivatedAt;
  
  bool get isPremium => _isPremium && !isExpired;
  bool get isLoading => _isLoading;
  DateTime? get premiumActivatedAt => _premiumActivatedAt;
  
  /// Check if premium has expired (30 days passed since activation)
  bool get isExpired {
    if (!_isPremium || _premiumActivatedAt == null) return true;
    final expirationDate = _premiumActivatedAt!.add(Duration(days: _premiumDurationDays));
    return DateTime.now().isAfter(expirationDate);
  }
  
  /// Get expiration date
  DateTime? get expirationDate {
    if (_premiumActivatedAt == null) return null;
    return _premiumActivatedAt!.add(Duration(days: _premiumDurationDays));
  }
  
  /// Get days until expiration (negative if already expired)
  int get daysUntilExpiration {
    if (_premiumActivatedAt == null) return 0;
    final expDate = expirationDate!;
    return expDate.difference(DateTime.now()).inDays;
  }
  
  /// Check if premium is expiring soon (within 3 days)
  bool get isExpiringSoon {
    if (!_isPremium || isExpired) return false;
    final days = daysUntilExpiration;
    return days >= 0 && days <= _warningDaysBeforeExpiration;
  }
  
  PremiumService() {
    _initializeAuthListener();
  }
  
  /// Initialize auth state listener to reload premium status on user change
  void _initializeAuthListener() {
    _auth.authStateChanges().listen((User? user) {
      if (user != null) {
        _loadPremiumStatusFromFirestore(user.uid);
      } else {
        // User logged out - reset premium status
        _isPremium = false;
        _premiumActivatedAt = null;
        _isLoading = false;
        notifyListeners();
      }
    });
  }
  
  /// Load premium status from Firestore for the given user
  Future<void> _loadPremiumStatusFromFirestore(String uid) async {
    try {
      _isLoading = true;
      notifyListeners();
      
      final doc = await _firestore.collection('users').doc(uid).get();
      
      if (doc.exists) {
        final data = doc.data();
        _isPremium = data?['isPremium'] ?? false;
        
        // Parse activation date
        final activatedAtStr = data?['premiumActivatedAt'];
        if (activatedAtStr != null) {
          _premiumActivatedAt = DateTime.parse(activatedAtStr);
        } else {
          _premiumActivatedAt = null;
        }
        
        // Auto-deactivate if expired
        if (_isPremium && isExpired) {
          await _deactivateExpiredPremium(uid);
        }
      } else {
        _isPremium = false;
        _premiumActivatedAt = null;
      }
    } catch (e) {
      if (!kReleaseMode) {
        debugPrint('Error loading premium status: $e');
      }
      _isPremium = false;
      _premiumActivatedAt = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Deactivate expired premium in Firestore
  Future<void> _deactivateExpiredPremium(String uid) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'isPremium': false,
        'updatedAt': DateTime.now().toIso8601String(),
      });
      _isPremium = false;
      if (!kReleaseMode) {
        debugPrint('Premium expired and deactivated');
      }
    } catch (e) {
      if (!kReleaseMode) {
        debugPrint('Error deactivating expired premium: $e');
      }
    }
  }
  
  /// Reload premium status for current user
  Future<void> reload() async {
    final user = _auth.currentUser;
    if (user != null) {
      await _loadPremiumStatusFromFirestore(user.uid);
    }
  }
  
  /// Generate SHA-256 hash of the code for secure comparison
  String _hashCode(String code) {
    final bytes = utf8.encode(code.toLowerCase().trim());
    final digest = sha256.convert(bytes);
    return digest.toString();
  }
  
  /// Validate premium code against Firestore (secure, server-side validation)
  /// 
  /// Premium codes are stored in Firestore 'premium_codes' collection:
  /// Document ID: the SHA-256 hash of the code
  /// Fields: { isActive: true, usageLimit: number, usedCount: number }
  Future<bool> _validateCodeFromFirestore(String code) async {
    try {
      final codeHash = _hashCode(code);
      
      final doc = await _firestore.collection('premium_codes').doc(codeHash).get();
      
      if (!doc.exists) {
        return false;
      }
      
      final data = doc.data()!;
      final isActive = data['isActive'] ?? false;
      final usageLimit = data['usageLimit'] ?? 0;
      final usedCount = data['usedCount'] ?? 0;
      
      // Check if code is active and hasn't exceeded usage limit
      if (!isActive) return false;
      if (usageLimit > 0 && usedCount >= usageLimit) return false;
      
      // Increment usage count
      await _firestore.collection('premium_codes').doc(codeHash).update({
        'usedCount': FieldValue.increment(1),
        'lastUsedAt': DateTime.now().toIso8601String(),
      });
      
      return true;
    } catch (e) {
      if (!kReleaseMode) {
        debugPrint('Error validating premium code: $e');
      }
      return false;
    }
  }
  
  /// Activate premium with code - validates against Firestore, then saves to user
  Future<bool> activateWithCode(String code) async {
    final user = _auth.currentUser;
    if (user == null) {
      if (!kReleaseMode) {
        debugPrint('Cannot activate premium: No user logged in');
      }
      return false;
    }
    
    // Validate code against Firestore
    final isValidCode = await _validateCodeFromFirestore(code);
    if (!isValidCode) {
      return false;
    }
    
    try {
      final now = DateTime.now();
      await _firestore.collection('users').doc(user.uid).update({
        'isPremium': true,
        'premiumActivatedAt': now.toIso8601String(),
        'updatedAt': now.toIso8601String(),
      });
      
      _isPremium = true;
      _premiumActivatedAt = now;
      notifyListeners();
      return true;
    } catch (e) {
      if (!kReleaseMode) {
        debugPrint('Error activating premium: $e');
      }
      return false;
    }
  }
  
  /// Deactivate premium (for testing or when subscription expires)
  Future<void> deactivatePremium() async {
    final user = _auth.currentUser;
    if (user == null) {
      _isPremium = false;
      _premiumActivatedAt = null;
      notifyListeners();
      return;
    }
    
    try {
      await _firestore.collection('users').doc(user.uid).update({
        'isPremium': false,
        'updatedAt': DateTime.now().toIso8601String(),
      });
      
      _isPremium = false;
      _premiumActivatedAt = null;
      notifyListeners();
    } catch (e) {
      debugPrint('Error deactivating premium: $e');
      // Still update local state
      _isPremium = false;
      _premiumActivatedAt = null;
      notifyListeners();
    }
  }
  
  /// Check if user has premium access
  Future<bool> checkPremiumStatus() async {
    await reload();
    return isPremium;
  }
}
