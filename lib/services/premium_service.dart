import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'dart:async';
import 'dart:convert';

/// Premium Service - Manages premium access state.
///
/// Backed by an auto-renewable subscription product (`earn_tab_premium_sub_1499`).
/// Subscription status is refreshed silently at startup via `restorePurchases`.
class PremiumService extends ChangeNotifier {
  static const int _premiumDurationDays = 30;
  static const int _warningDaysBeforeExpiration = 3;
  static const int _storeProductRetryCount = 8;
  static const Duration _storeProductRetryDelay = Duration(milliseconds: 1500);
  static const String _storePremiumField = 'hasStorePremium';

  // Keep these IDs exactly the same in App Store Connect and Google Play Console.
  static const String monthlyProductId = 'earn_tab_premium_monthly_6999';
  static const String sixMonthProductId = 'earn_tab_premium_sub_1499';
  static const String yearlyProductId = 'earn_tab_premium_yearly_24999';

  static const String _androidPremiumProductId = sixMonthProductId;
  static const List<String> _iosMonthlyProductIds = <String>[
    monthlyProductId,
    'earn_tab_premium_monthly',
    'earn_tab_monthly_pro',
    'com.firstapp.earntab.earn_tab_premium_monthly_6999',
  ];
  static const List<String> _iosSixMonthProductIds = <String>[
    sixMonthProductId,
    'earn_tab_premium_sub_1499',
    'earn_tab_premium_1499',
    'earn_tab_premium.1499',
    'earntab_premium_1499',
    'com.firstapp.earntab.earn_tab_premium_sub_1499',
    'com.firstapp.earntab.earn_tab_premium_1499',
    'com.firstapp.earntab.premium_1499',
  ];
  static const List<String> _iosYearlyProductIds = <String>[
    yearlyProductId,
    'earn_tab_premium_yearly',
    'earn_tab_yearly_pro',
    'com.firstapp.earntab.earn_tab_premium_yearly_24999',
  ];

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  Completer<bool>? _purchaseCompleter;
  Timer? _productRefreshTimer;

  bool _isPremium = false;
  bool _isLoading = true;
  DateTime? _premiumActivatedAt;

  bool _hasStorePremium = false;
  bool _isStoreAvailable = false;
  bool _isPurchasing = false;
  String? _storeError;
  ProductDetails? _premiumProduct;
  final Map<String, ProductDetails> _storeProductsById =
      <String, ProductDetails>{};
  String? _resolvedStoreProductId;

  bool get isPremium => _hasStorePremium || (_isPremium && !isExpired);
  bool get isLoading => _isLoading;
  DateTime? get premiumActivatedAt => _premiumActivatedAt;
  bool get hasStorePremium => _hasStorePremium;
  bool get isStoreAvailable => _isStoreAvailable;
  bool get canPurchaseFromStore => _isStoreAvailable && _premiumProduct != null;
  bool get canRedeemAppStoreOfferCode =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.iOS &&
      !_hasStorePremium;
  bool get isPurchasing => _isPurchasing;
  String? get storeError => _storeError;
  String? get storePriceLabel => _premiumProduct?.price;
  String get storeProductId =>
      _resolvedStoreProductId ?? _preferredStoreProductId;

  /// Check if premium has expired (30 days passed since activation)
  bool get isExpired {
    if (_hasStorePremium) return false;
    if (!_isPremium || _premiumActivatedAt == null) return true;
    final expirationDate = _premiumActivatedAt!.add(
      Duration(days: _premiumDurationDays),
    );
    return DateTime.now().isAfter(expirationDate);
  }

  /// Get expiration date
  DateTime? get expirationDate {
    if (_hasStorePremium) return null;
    if (_premiumActivatedAt == null) return null;
    return _premiumActivatedAt!.add(Duration(days: _premiumDurationDays));
  }

  /// Get days until expiration (negative if already expired)
  int get daysUntilExpiration {
    if (_hasStorePremium) return 0;
    if (_premiumActivatedAt == null) return 0;
    final expDate = expirationDate!;
    return expDate.difference(DateTime.now()).inDays;
  }

  /// Check if premium is expiring soon (within 3 days)
  bool get isExpiringSoon {
    if (_hasStorePremium) return false;
    if (!_isPremium || isExpired) return false;
    final days = daysUntilExpiration;
    return days >= 0 && days <= _warningDaysBeforeExpiration;
  }

  PremiumService() {
    _initializeAuthListener();
    _initializeStore();
  }

  Set<String> get _candidateStoreProductIds {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return <String>{
        ..._iosMonthlyProductIds,
        ..._iosSixMonthProductIds,
        ..._iosYearlyProductIds,
      };
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return <String>{_androidPremiumProductId};
    }
    return <String>{};
  }

  String get _preferredStoreProductId {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return _iosSixMonthProductIds.first;
    }
    return _androidPremiumProductId;
  }

  bool _isKnownStoreProductId(String productId) {
    return _candidateStoreProductIds.contains(productId);
  }

  String? resolvedProductIdFor(String preferredProductId) {
    final candidates = _candidateIdsForPreferredProduct(preferredProductId);
    for (final id in candidates) {
      if (_storeProductsById.containsKey(id)) return id;
    }
    return null;
  }

  String? storePriceLabelFor(String preferredProductId) {
    final resolvedId = resolvedProductIdFor(preferredProductId);
    return resolvedId == null ? null : _storeProductsById[resolvedId]?.price;
  }

  List<String> _candidateIdsForPreferredProduct(String preferredProductId) {
    if (preferredProductId == monthlyProductId) return _iosMonthlyProductIds;
    if (preferredProductId == yearlyProductId) return _iosYearlyProductIds;
    return _iosSixMonthProductIds;
  }

  /// Initialize auth state listener to reload premium status on user change
  void _initializeAuthListener() {
    _authSubscription = _auth.authStateChanges().listen((User? user) {
      if (user != null) {
        _loadPremiumStatusFromFirestore(user.uid);
      } else {
        // User logged out - reset premium status
        _isPremium = false;
        _premiumActivatedAt = null;
        _hasStorePremium = false;
        _isLoading = false;
        notifyListeners();
      }
    });
  }

  Future<void> _initializeStore() async {
    if (kIsWeb || _candidateStoreProductIds.isEmpty) return;

    try {
      _isStoreAvailable = await _inAppPurchase.isAvailable();
      if (!_isStoreAvailable) {
        _storeError = null;
        notifyListeners();
        return;
      }

      _purchaseSubscription ??= _inAppPurchase.purchaseStream.listen(
        _handlePurchaseUpdates,
        onError: (Object error) {
          _storeError = 'Odeme baglantisi hatasi olustu. Lutfen tekrar dene.';
          _isPurchasing = false;
          _completePendingPurchaseFlow(false);
          notifyListeners();
        },
      );

      final loaded = await _loadStoreProduct();
      if (!loaded) {
        _startBackgroundProductRefresh();
      }

      // Silently refresh subscription status at startup so an expired or
      // canceled auto-renewable subscription is reflected in the UI.
      _silentlyRefreshSubscriptionStatus();
    } catch (e) {
      if (!kReleaseMode) {
        debugPrint('Store init error: $e');
      }
      _storeError = null;
      notifyListeners();
    }
  }

  /// Silently restores purchases on startup to refresh the subscription state
  /// without showing any UI loading indicators.
  Future<void> _silentlyRefreshSubscriptionStatus() async {
    if (kIsWeb || !_isStoreAvailable) return;
    try {
      await _inAppPurchase.restorePurchases();
    } catch (e) {
      if (!kReleaseMode) {
        debugPrint('Silent restore error: $e');
      }
    }
  }

  Future<bool> _loadStoreProduct() async {
    if (!_isStoreAvailable || _candidateStoreProductIds.isEmpty) return false;

    for (int attempt = 1; attempt <= _storeProductRetryCount; attempt++) {
      final response = await _inAppPurchase.queryProductDetails(
        _candidateStoreProductIds,
      );

      if (response.notFoundIDs.isNotEmpty && !kReleaseMode) {
        debugPrint('IAP not found IDs: ${response.notFoundIDs}');
      }
      if (response.error != null && !kReleaseMode) {
        debugPrint('IAP query error (attempt $attempt): ${response.error}');
      }

      if (response.productDetails.isNotEmpty) {
        _storeProductsById
          ..clear()
          ..addEntries(
            response.productDetails.map(
              (product) => MapEntry(product.id, product),
            ),
          );
        final preferredId = _preferredStoreProductId;
        ProductDetails selectedProduct = response.productDetails.first;
        for (final product in response.productDetails) {
          if (product.id == preferredId) {
            selectedProduct = product;
            break;
          }
        }
        _premiumProduct = selectedProduct;
        _resolvedStoreProductId = _premiumProduct!.id;
        _storeError = null;
        _stopBackgroundProductRefresh();
        notifyListeners();
        return true;
      }

      if (attempt < _storeProductRetryCount) {
        await Future<void>.delayed(_storeProductRetryDelay);
      }
    }

    _storeError = null;
    notifyListeners();
    return false;
  }

  void _startBackgroundProductRefresh() {
    if (_productRefreshTimer != null) return;
    _productRefreshTimer = Timer.periodic(const Duration(seconds: 3), (
      timer,
    ) async {
      if (_premiumProduct != null || !_isStoreAvailable || _isPurchasing) {
        _stopBackgroundProductRefresh();
        return;
      }
      final loaded = await _loadStoreProduct();
      if (loaded) {
        _stopBackgroundProductRefresh();
      }
    });
  }

  void _stopBackgroundProductRefresh() {
    _productRefreshTimer?.cancel();
    _productRefreshTimer = null;
  }

  Future<void> _handlePurchaseUpdates(
    List<PurchaseDetails> purchaseDetailsList,
  ) async {
    bool hasSuccess = false;

    for (final purchaseDetails in purchaseDetailsList) {
      final isTargetProduct = _isKnownStoreProductId(purchaseDetails.productID);

      if (purchaseDetails.status == PurchaseStatus.pending && isTargetProduct) {
        _isPurchasing = true;
      } else if (purchaseDetails.status == PurchaseStatus.error &&
          isTargetProduct) {
        _storeError =
            purchaseDetails.error?.message ?? 'Satın alma hatası oluştu.';
        _isPurchasing = false;
        _completePendingPurchaseFlow(false);
      } else if (purchaseDetails.status == PurchaseStatus.canceled &&
          isTargetProduct) {
        _storeError = 'Satın alma iptal edildi.';
        _isPurchasing = false;
        _completePendingPurchaseFlow(false);
      } else if ((purchaseDetails.status == PurchaseStatus.purchased ||
              purchaseDetails.status == PurchaseStatus.restored) &&
          isTargetProduct) {
        await _markStorePremiumPurchased();
        hasSuccess = true;
      }

      if (purchaseDetails.pendingCompletePurchase) {
        await _inAppPurchase.completePurchase(purchaseDetails);
      }
    }

    if (hasSuccess) {
      _completePendingPurchaseFlow(true);
    }
    notifyListeners();
  }

  void _completePendingPurchaseFlow(bool result) {
    final completer = _purchaseCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete(result);
    }
  }

  Future<bool> purchasePremium() async {
    return purchasePremiumProduct(_preferredStoreProductId);
  }

  Future<bool> purchasePremiumProduct(String preferredProductId) async {
    if (kIsWeb) {
      _storeError = 'Web sürümünde store satın alma desteklenmiyor.';
      notifyListeners();
      return false;
    }

    if (!_isStoreAvailable) {
      await _initializeStore();
      if (!_isStoreAvailable) {
        _storeError = 'Odeme servisine baglanilamadi. Lutfen tekrar dene.';
        notifyListeners();
        return false;
      }
    }

    _storeError = null;
    _isPurchasing = true;
    notifyListeners();

    final hasProduct = await _loadStoreProduct();
    final resolvedProductId = resolvedProductIdFor(preferredProductId);
    final selectedProduct = resolvedProductId == null
        ? null
        : _storeProductsById[resolvedProductId];

    if (!hasProduct || selectedProduct == null) {
      _storeError = null;
      _isPurchasing = false;
      _startBackgroundProductRefresh();
      notifyListeners();
      return false;
    }

    _purchaseCompleter = Completer<bool>();
    notifyListeners();

    try {
      _premiumProduct = selectedProduct;
      _resolvedStoreProductId = selectedProduct.id;
      final purchaseParam = PurchaseParam(productDetails: selectedProduct);
      final started = await _inAppPurchase.buyNonConsumable(
        purchaseParam: purchaseParam,
      );

      if (!started) {
        _storeError = 'Satın alma başlatılamadı.';
        _isPurchasing = false;
        _completePendingPurchaseFlow(false);
        notifyListeners();
        return false;
      }

      final result = await _purchaseCompleter!.future.timeout(
        const Duration(minutes: 2),
        onTimeout: () {
          _storeError = 'Satın alma zaman aşımına uğradı.';
          _completePendingPurchaseFlow(false);
          return false;
        },
      );

      _isPurchasing = false;
      notifyListeners();
      return result;
    } catch (e) {
      _storeError = 'Satın alma sırasında hata oluştu: $e';
      _isPurchasing = false;
      _completePendingPurchaseFlow(false);
      notifyListeners();
      return false;
    } finally {
      _purchaseCompleter = null;
    }
  }

  Future<bool> restorePurchases() async {
    if (kIsWeb) return false;
    if (!_isStoreAvailable) {
      await _initializeStore();
      if (!_isStoreAvailable) {
        _storeError = 'Odeme servisine baglanilamadi. Lutfen tekrar dene.';
        notifyListeners();
        return false;
      }
    }

    _storeError = null;
    _isPurchasing = true;
    _purchaseCompleter = Completer<bool>();
    notifyListeners();

    try {
      await _inAppPurchase.restorePurchases();

      final result = await _purchaseCompleter!.future.timeout(
        const Duration(seconds: 60),
        onTimeout: () => _hasStorePremium,
      );

      if (!result && !_hasStorePremium) {
        _storeError = 'Geri yüklenecek premium satın alma bulunamadı.';
      }

      _isPurchasing = false;
      notifyListeners();
      return result;
    } catch (e) {
      _storeError = 'Restore hatası: $e';
      _isPurchasing = false;
      notifyListeners();
      return false;
    } finally {
      _purchaseCompleter = null;
    }
  }

  Future<bool> presentOfferCodeRedemptionSheet() async {
    if (!canRedeemAppStoreOfferCode) {
      _storeError =
          'Offer kodlari yalnizca iOS App Store uzerinden kullanilabilir.';
      notifyListeners();
      return false;
    }

    if (!_isStoreAvailable) {
      await _initializeStore();
      if (!_isStoreAvailable) {
        _storeError = 'Odeme servisine baglanilamadi. Lutfen tekrar dene.';
        notifyListeners();
        return false;
      }
    }

    try {
      _storeError = null;
      notifyListeners();
      final iosPlatformAddition = _inAppPurchase
          .getPlatformAddition<InAppPurchaseStoreKitPlatformAddition>();
      await iosPlatformAddition.presentCodeRedemptionSheet();
      return true;
    } catch (e) {
      _storeError = 'Kod kullanma ekrani acilamadi: $e';
      notifyListeners();
      return false;
    }
  }

  String _hashCode(String code) {
    final bytes = utf8.encode(code.toLowerCase().trim());
    return sha256.convert(bytes).toString();
  }

  Future<bool> activateWithCode(String code) async {
    final user = _auth.currentUser;
    if (user == null) {
      _storeError = 'Kod kullanmak icin giris yapmalisin.';
      notifyListeners();
      return false;
    }

    final trimmedCode = code.trim();
    if (trimmedCode.isEmpty) {
      _storeError = 'Lutfen bir kod gir.';
      notifyListeners();
      return false;
    }

    final codeHash = _hashCode(trimmedCode);
    final codeRef = _firestore.collection('premium_codes').doc(codeHash);
    final userRef = _firestore.collection('users').doc(user.uid);
    final now = DateTime.now();

    try {
      final codeSnapshot = await codeRef.get();
      if (!codeSnapshot.exists) {
        _storeError = 'Gecersiz kod. Lutfen tekrar dene.';
        notifyListeners();
        return false;
      }

      final data = codeSnapshot.data() ?? <String, dynamic>{};
      final isActive = data['isActive'] == true;
      final usageLimit = (data['usageLimit'] as num?)?.toInt() ?? 0;
      final usedCount = (data['usedCount'] as num?)?.toInt() ?? 0;
      if (!isActive || (usageLimit > 0 && usedCount >= usageLimit)) {
        _storeError = 'Bu kod artik kullanilamiyor.';
        notifyListeners();
        return false;
      }

      await codeRef.update({
        'usedCount': FieldValue.increment(1),
        'lastUsedAt': now.toIso8601String(),
        'lastUsedBy': user.uid,
      });

      await userRef.update({
        'isPremium': true,
        'premiumActivatedAt': now.toIso8601String(),
        'lastRedeemedCodeHash': codeHash,
        'updatedAt': now.toIso8601String(),
      });

      _isPremium = true;
      _premiumActivatedAt = now;
      _storeError = null;
      notifyListeners();
      return true;
    } catch (e) {
      _storeError = 'Kod kullanilirken hata olustu. Lutfen tekrar dene.';
      if (!kReleaseMode) {
        debugPrint('Premium code activation error: $e');
      }
      notifyListeners();
      return false;
    }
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
        _hasStorePremium =
            _hasStorePremium || (data?[_storePremiumField] == true);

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
        _storePremiumField: false,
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

  /// Manual retry hook for paywall screen.
  Future<void> refreshStoreStatus() async {
    _storeError = null;
    await _initializeStore();
    if (_premiumProduct == null && _isStoreAvailable) {
      _startBackgroundProductRefresh();
    }
  }

  Future<void> _markStorePremiumPurchased() async {
    _hasStorePremium = true;
    _storeError = null;
    _isPurchasing = false;
    await _persistStorePremium(true);
  }

  Future<void> _persistStorePremium(bool hasPremium) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _firestore.collection('users').doc(user.uid).set({
        _storePremiumField: hasPremium,
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));
    } catch (e) {
      if (!kReleaseMode) {
        debugPrint('Error saving store premium state: $e');
      }
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _purchaseSubscription?.cancel();
    _stopBackgroundProductRefresh();
    super.dispose();
  }
}
