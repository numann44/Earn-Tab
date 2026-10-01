import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/constants/app_colors.dart';
import '../core/utils/localized_app_text.dart';
import '../services/premium_service.dart';
import '../l10n/app_localizations.dart';

/// URLs required for Apple's auto-renewing subscription disclosure
/// (App Store Review Guideline 3.1.2(a)).
///
/// `_termsOfUseUrl` uses Apple's Standard EULA, which is acceptable per
/// Apple's documentation when a custom EULA is not provided.
/// `_privacyPolicyUrl` should point to the developer's hosted privacy policy.
const String _termsOfUseUrl =
    'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';
const String _privacyPolicyUrl = 'https://earntab.app/privacy';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen>
    with SingleTickerProviderStateMixin {
  static const Color _ink = Color(0xFF162033);
  static const Color _mutedInk = Color(0xFF64748B);
  static const Color _line = Color(0xFFE2E8F0);
  static const Color _softTeal = Color(0xFFE8F7F4);
  static const Color _accentGreen = Color(0xFF159A8C);

  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  final TextEditingController _offerCodeController = TextEditingController();
  bool _isApplyingOfferCode = false;
  String? _offerCodeError;
  String _selectedProductId = PremiumService.sixMonthProductId;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 0.98, end: 1.02).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<PremiumService>(context, listen: false).refreshStoreStatus();
    });
  }

  @override
  void dispose() {
    _offerCodeController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _buyFromStore() async {
    final premiumService = Provider.of<PremiumService>(context, listen: false);
    final success = await premiumService.purchasePremiumProduct(
      _selectedProductId,
    );
    if (!mounted) return;

    if (success) {
      _showSuccessDialog();
    }
  }

  Future<void> _restorePurchase() async {
    final premiumService = Provider.of<PremiumService>(context, listen: false);
    final success = await premiumService.restorePurchases();
    if (!mounted) return;

    if (success && premiumService.isPremium) {
      _showSuccessDialog();
    }
  }

  Future<void> _redeemOfferCode() async {
    final premiumService = Provider.of<PremiumService>(context, listen: false);
    await premiumService.presentOfferCodeRedemptionSheet();
  }

  Future<void> _applyManualOfferCode() async {
    final l10n = AppLocalizations.of(context)!;
    final code = _offerCodeController.text.trim();
    if (code.isEmpty) {
      setState(() => _offerCodeError = l10n.pleaseEnterCode);
      return;
    }

    setState(() {
      _isApplyingOfferCode = true;
      _offerCodeError = null;
    });

    final premiumService = Provider.of<PremiumService>(context, listen: false);
    final success = await premiumService.activateWithCode(code);
    if (!mounted) return;

    setState(() {
      _isApplyingOfferCode = false;
      _offerCodeError = success
          ? null
          : premiumService.storeError ?? l10n.invalidCode;
    });

    if (success) {
      _offerCodeController.clear();
      _showSuccessDialog();
    }
  }

  Future<void> _openExternalUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Best effort: silently fail if no browser is available.
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.secondaryLight, AppColors.primaryLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 42),
            ),
            const SizedBox(height: 20),
            Text(
              AppLocalizations.of(context)!.premiumActivated,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              AppLocalizations.of(context)!.welcomePremium,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: _mutedInk),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop(true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(AppLocalizations.of(context)!.startUsingPremium),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final premiumService = Provider.of<PremiumService>(context);
    final bool canBuy =
        !premiumService.isPurchasing && !premiumService.hasStorePremium;
    final String? localizedStorePrice = premiumService.storePriceLabel;
    final bool isTurkish = LocalizedAppText.isTurkish(context);
    final String heroSubtitle = isTurkish
        ? 'Kazancini, harcamalarini ve hedeflerini daha net yonetmek icin daha akilli araclar.'
        : 'Smarter tools to understand your earnings, expenses, and goals with less effort.';
    final String confidenceLine = isTurkish
        ? 'Istedigin zaman App Store ayarlarindan yonetebilirsin.'
        : 'Manage or cancel anytime from your App Store settings.';
    final String monthlyPrice =
        premiumService.storePriceLabelFor(PremiumService.monthlyProductId) ??
        (isTurkish ? '69,99 TL' : '\$6.99');
    final String sixMonthPrice =
        premiumService.storePriceLabelFor(PremiumService.sixMonthProductId) ??
        localizedStorePrice ??
        (isTurkish ? '149,99 TL' : '\$14.99');
    final String yearlyPrice =
        premiumService.storePriceLabelFor(PremiumService.yearlyProductId) ??
        (isTurkish ? '249,99 TL' : '\$24.99');
    final String displayPrice =
        _selectedProductId == PremiumService.monthlyProductId
        ? monthlyPrice
        : (_selectedProductId == PremiumService.yearlyProductId
              ? yearlyPrice
              : sixMonthPrice);
    final bool usesEstimatedPrice =
        premiumService.storePriceLabelFor(_selectedProductId) == null;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFC),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF8FBFF), Color(0xFFF2F8F7)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close, color: _ink, size: 26),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _line),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.diamond_outlined,
                            color: AppColors.primary,
                            size: 16,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Premium',
                            style: TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  child: Column(
                    children: [
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          ScaleTransition(
                            scale: _scaleAnimation,
                            child: Container(
                              width: 66,
                              height: 66,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: _line),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withAlpha(18),
                                    blurRadius: 22,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.workspace_premium_outlined,
                                size: 34,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.unlockPremium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    color: _ink,
                                    height: 1.05,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  heroSubtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: _mutedInk,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _buildPurchasePanel(
                        context,
                        l10n: l10n,
                        premiumService: premiumService,
                        canBuy: canBuy,
                        displayPrice: displayPrice,
                        monthlyPrice: monthlyPrice,
                        sixMonthPrice: sixMonthPrice,
                        yearlyPrice: yearlyPrice,
                        selectedProductId: _selectedProductId,
                        onPlanSelected: (productId) {
                          setState(() => _selectedProductId = productId);
                        },
                        usesEstimatedPrice: usesEstimatedPrice,
                        confidenceLine: confidenceLine,
                      ),
                      const SizedBox(height: 18),
                      _buildSubscriptionDisclosure(
                        context,
                        localizedStorePrice: localizedStorePrice,
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPurchasePanel(
    BuildContext context, {
    required AppLocalizations l10n,
    required PremiumService premiumService,
    required bool canBuy,
    required String displayPrice,
    required String monthlyPrice,
    required String sixMonthPrice,
    required String yearlyPrice,
    required String selectedProductId,
    required ValueChanged<String> onPlanSelected,
    required bool usesEstimatedPrice,
    required String confidenceLine,
  }) {
    final bool isTurkish = LocalizedAppText.isTurkish(context);
    final String monthlyTitle = isTurkish ? 'Aylik Pro' : 'Monthly Pro';
    final String seasonalTitle = isTurkish ? '6 Aylik Pro' : '6 Month Pro';
    final String yearlyTitle = isTurkish ? 'Yillik Pro' : 'Yearly Pro';
    final bool isSixMonthSelected =
        selectedProductId == PremiumService.sixMonthProductId;
    final String trialLine = isTurkish
        ? '7 gun ucretsiz deneme ile basla'
        : 'Start with a 7-day free trial';
    final String estimatedPriceNote = isTurkish
        ? 'App Store baglantisi yenilenince magaza fiyati otomatik guncellenir.'
        : 'The store price updates automatically when App Store is available.';
    final String verifiedPriceNote = isTurkish
        ? 'App Store tarafindan dogrulanan guncel fiyat.'
        : 'Current price verified by the App Store.';
    final String paymentTrust = isTurkish
        ? 'Guvenli App Store odemesi'
        : 'Secure App Store checkout';
    final String offerCodeTitle = isTurkish
        ? 'Offer code veya promo kodun var mi?'
        : 'Have an offer code?';
    final String offerCodeSubtitle = isTurkish
        ? 'Kodunu gir veya App Store kodunu kullan.'
        : 'Enter your code or redeem an App Store code.';
    final String applyCodeLabel = isTurkish ? 'Uygula' : 'Apply';
    final String storeRetryHint = isTurkish
        ? 'Magaza bilgileri yuklenmezse tekrar deneyebilirsin.'
        : 'If store details do not load, you can try again.';
    final String selectedCta =
        selectedProductId == PremiumService.sixMonthProductId
        ? (isTurkish ? '7 Gun Ucretsiz Dene' : 'Start 7-Day Free Trial')
        : (isTurkish ? 'Devam Et' : 'Continue');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFDCEAF7)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(18),
            blurRadius: 30,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 15),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFEAF4FF), Color(0xFFE8F7F4)],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFB8DDF6)),
            ),
            child: Column(
              children: [
                _buildSelectablePlanCard(
                  title: seasonalTitle,
                  price: sixMonthPrice,
                  period: isTurkish ? '/ 6 ay' : '/ 6 mo',
                  subtitle: trialLine,
                  productId: PremiumService.sixMonthProductId,
                  selectedProductId: selectedProductId,
                  onTap: onPlanSelected,
                  isBestOffer: true,
                  paymentTrust: paymentTrust,
                  isFeatured: true,
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(210),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withAlpha(180)),
                  ),
                  child: Column(
                    children: [
                      _buildIncludedFeature(
                        Icons.bar_chart_rounded,
                        l10n.featureStatistics,
                        l10n.featureStatisticsDesc,
                        AppColors.primary,
                      ),
                      _buildIncludedFeature(
                        Icons.psychology_alt_rounded,
                        l10n.featureFinancialAssistant,
                        l10n.featureFinancialAssistantDesc,
                        AppColors.secondary,
                      ),
                      _buildIncludedFeature(
                        Icons.currency_exchange_rounded,
                        l10n.featureCurrencyConverter,
                        l10n.featureCurrencyConverterDesc,
                        const Color(0xFFE29A16),
                      ),
                      _buildIncludedFeature(
                        Icons.rocket_launch_rounded,
                        l10n.featureMoreTools,
                        l10n.featureMoreToolsDesc,
                        const Color(0xFF475569),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _buildPlanBullet(
                  Icons.autorenew_rounded,
                  isSixMonthSelected
                      ? (isTurkish
                            ? 'Deneme bitince $sixMonthPrice / 6 ay olarak yenilenir; istedigin zaman iptal edebilirsin.'
                            : 'After the trial, renews at $sixMonthPrice / 6 months; cancel anytime.')
                      : (isTurkish
                            ? 'Secilen plan App Store uzerinden guvenli sekilde onaylanir.'
                            : 'The selected plan is confirmed securely through the App Store.'),
                ),
                _buildPlanBullet(
                  Icons.lock_outline_rounded,
                  usesEstimatedPrice ? estimatedPriceNote : verifiedPriceNote,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _buildCompactPlanRow(
            title: monthlyTitle,
            price: isTurkish ? '$monthlyPrice / ay' : '$monthlyPrice / mo',
            subtitle: isTurkish
                ? 'Esnek ama daha yuksek aylik fiyat'
                : 'Flexible, higher monthly cost',
            icon: Icons.calendar_month_rounded,
            productId: PremiumService.monthlyProductId,
            selectedProductId: selectedProductId,
            onTap: onPlanSelected,
          ),
          const SizedBox(height: 8),
          _buildCompactPlanRow(
            title: yearlyTitle,
            price: isTurkish ? '$yearlyPrice / yil' : '$yearlyPrice / yr',
            subtitle: isTurkish
                ? 'Uzun vadeli alternatif'
                : 'Long-term alternative',
            icon: Icons.event_available_rounded,
            productId: PremiumService.yearlyProductId,
            selectedProductId: selectedProductId,
            onTap: onPlanSelected,
          ),
          const SizedBox(height: 14),
          Text(
            confidenceLine,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: _mutedInk,
              height: 1.35,
            ),
          ),
          if (premiumService.storeError != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                premiumService.storeError!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFFBE123C),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: canBuy ? _buyFromStore : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFCBD5E1),
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: premiumService.isPurchasing
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            premiumService.hasStorePremium
                                ? LocalizedAppText.premiumActive(context)
                                : selectedCta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (!premiumService.hasStorePremium) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded, size: 19),
                        ],
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 10),
          _buildRestoreLink(context, isBusy: premiumService.isPurchasing),
          if (!premiumService.hasStorePremium) ...[
            const SizedBox(height: 8),
            _buildOfferCodeBox(
              title: offerCodeTitle,
              subtitle: offerCodeSubtitle,
              applyLabel: applyCodeLabel,
              canUseStoreCode: premiumService.canRedeemAppStoreOfferCode,
              isBusy: premiumService.isPurchasing || _isApplyingOfferCode,
            ),
          ],
          if (!premiumService.hasStorePremium &&
              !premiumService.canPurchaseFromStore) ...[
            const SizedBox(height: 10),
            _buildStoreRetryNotice(
              context,
              hint: storeRetryHint,
              isBusy: premiumService.isPurchasing,
              onRetry: premiumService.refreshStoreStatus,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRestoreLink(BuildContext context, {required bool isBusy}) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Text(
          LocalizedAppText.restorePurchasesHint(context),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _mutedInk,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        TextButton(
          onPressed: isBusy ? null : _restorePurchase,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          ),
          child: Text(
            LocalizedAppText.restorePurchases(context),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }

  Widget _buildStoreRetryNotice(
    BuildContext context, {
    required String hint,
    required bool isBusy,
    required VoidCallback onRetry,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: _mutedInk, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              hint,
              style: const TextStyle(
                color: _mutedInk,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ),
          TextButton(
            onPressed: isBusy ? null : onRetry,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            ),
            child: Text(
              LocalizedAppText.retry(context),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanBullet(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.secondary, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                color: _mutedInk,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectablePlanCard({
    required String title,
    required String price,
    required String period,
    required String subtitle,
    required String productId,
    required String selectedProductId,
    required ValueChanged<String> onTap,
    required bool isBestOffer,
    required String paymentTrust,
    required bool isFeatured,
  }) {
    final isSelected = productId == selectedProductId;
    return InkWell(
      onTap: () => onTap(productId),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white.withAlpha(235)
              : Colors.white.withAlpha(180),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.white.withAlpha(180),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (isBestOffer)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'BEST OFFER',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _softTeal,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        color: _accentGreen,
                        size: 14,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        paymentTrust,
                        style: const TextStyle(
                          color: _accentGreen,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          color: _ink,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: _accentGreen,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      price,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 25,
                        color: _ink,
                        fontWeight: FontWeight.w900,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          period,
                          style: const TextStyle(
                            fontSize: 12,
                            color: _mutedInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          isSelected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: isSelected
                              ? AppColors.primary
                              : const Color(0xFFCBD5E1),
                          size: 19,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIncludedFeature(
    IconData icon,
    String title,
    String description,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withAlpha(24),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(
                    color: _mutedInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.check_circle_rounded, color: _accentGreen, size: 18),
        ],
      ),
    );
  }

  Widget _buildOfferCodeBox({
    required String title,
    required String subtitle,
    required String applyLabel,
    required bool canUseStoreCode,
    required bool isBusy,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _softTeal,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.confirmation_number_outlined,
                  color: _accentGreen,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: _mutedInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _offerCodeController,
                  enabled: !isBusy,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => isBusy ? null : _applyManualOfferCode(),
                  onChanged: (_) {
                    if (_offerCodeError != null) {
                      setState(() => _offerCodeError = null);
                    }
                  },
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                  decoration: InputDecoration(
                    hintText: AppLocalizations.of(context)!.enterCodeHint,
                    hintStyle: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: _line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: _line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: isBusy ? null : _applyManualOfferCode,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accentGreen,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFCBD5E1),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isApplyingOfferCode
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          applyLabel,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                ),
              ),
            ],
          ),
          if (_offerCodeError != null) ...[
            const SizedBox(height: 8),
            Text(
              _offerCodeError!,
              style: const TextStyle(
                color: Color(0xFFBE123C),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (canUseStoreCode) ...[
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                onPressed: isBusy ? null : _redeemOfferCode,
                icon: const Icon(Icons.ios_share_rounded, size: 17),
                label: Text(LocalizedAppText.redeemOfferCode(context)),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompactPlanRow({
    required String title,
    required String price,
    required String subtitle,
    required IconData icon,
    required String productId,
    required String selectedProductId,
    required ValueChanged<String> onTap,
  }) {
    final isSelected = productId == selectedProductId;
    return InkWell(
      onTap: () => onTap(productId),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFEAF4FF)
              : Colors.white.withAlpha(225),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : _line,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isSelected ? Colors.white : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected ? AppColors.primary : _mutedInk,
                size: 20,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _mutedInk,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              price,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: _ink,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected ? AppColors.primary : const Color(0xFFCBD5E1),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  /// Auto-renewing subscription disclosure required by Apple
  /// (App Store Review Guideline 3.1.2(a)).
  Widget _buildSubscriptionDisclosure(
    BuildContext context, {
    String? localizedStorePrice,
  }) {
    final disclosure = LocalizedAppText.subscriptionAutoRenewDisclosure(
      context,
      localizedPrice: localizedStorePrice,
    );

    const TextStyle baseStyle = TextStyle(
      fontSize: 11,
      color: _mutedInk,
      height: 1.35,
    );
    const TextStyle linkStyle = TextStyle(
      fontSize: 11,
      color: AppColors.primaryDark,
      decoration: TextDecoration.underline,
      height: 1.35,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(205),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LocalizedAppText.subscriptionTitle(context),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        LocalizedAppText.subscriptionDuration(context),
                        style: baseStyle,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(disclosure, style: baseStyle, textAlign: TextAlign.left),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              InkWell(
                onTap: () => _openExternalUrl(_termsOfUseUrl),
                child: Text(
                  LocalizedAppText.termsOfUse(context),
                  style: linkStyle,
                ),
              ),
              InkWell(
                onTap: () => _openExternalUrl(_privacyPolicyUrl),
                child: Text(
                  LocalizedAppText.privacyPolicy(context),
                  style: linkStyle,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
