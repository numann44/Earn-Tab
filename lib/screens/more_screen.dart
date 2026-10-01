import 'package:flutter/material.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import '../screens/usd_converter_screen.dart';
import '../screens/financial_assistant_screen.dart';
import '../models/shift.dart';
import '../models/expense.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_strings.dart';
import '../l10n/app_localizations.dart';
import '../services/premium_service.dart';
import 'premium_screen.dart';

class MoreScreen extends StatefulWidget {
  final VoidCallback? onNavigateToProfile;
  final List<Shift> allShifts;
  final List<Expense> allExpenses;

  const MoreScreen({
    super.key,
    this.onNavigateToProfile,
    required this.allShifts,
    required this.allExpenses,
  });

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  bool _notificationPermissionGranted = false;
  final InAppReview _inAppReview = InAppReview.instance;

  @override
  void initState() {
    super.initState();
    _checkNotificationPermission();
  }

  Future<void> _checkNotificationPermission() async {
    final status = await Permission.notification.status;
    setState(() {
      _notificationPermissionGranted = status.isGranted;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey[50],
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.of(context)!.more,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 20),

            // Account Section
            _buildSectionCard(AppLocalizations.of(context)!.accountSettings, [
              _buildOptionTile(
                Icons.person,
                AppLocalizations.of(context)!.personalInformation,
                AppLocalizations.of(context)!.updateYourEmail,
                Colors.blue,
                () {
                  widget.onNavigateToProfile?.call();
                },
              ),
              _buildNotificationTile(),
            ]),

            const SizedBox(height: 20),

            // Extra Tools Section
            _buildSectionCard(AppLocalizations.of(context)!.extraTools, [
              _buildOptionTile(
                Icons.currency_exchange,
                AppLocalizations.of(context)!.usdConverter,
                AppLocalizations.of(context)!.usdConverterSubtitle,
                Colors.green,
                () {
                  _checkPremiumAndNavigate(
                    context,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => UsdConverterScreen(
                          allShifts: widget.allShifts,
                          allExpenses: widget.allExpenses,
                        ),
                      ),
                    ),
                  );
                },
                isPremiumFeature: true,
              ),
              _buildOptionTile(
                Icons.psychology,
                AppLocalizations.of(context)!.financialAssistant,
                AppLocalizations.of(context)!.financialAssistantSubtitle,
                Colors.deepPurple,
                () {
                  _checkPremiumAndNavigate(
                    context,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => FinancialAssistantScreen(
                          allShifts: widget.allShifts,
                          allExpenses: widget.allExpenses,
                        ),
                      ),
                    ),
                  );
                },
                isPremiumFeature: true,
              ),
            ]),

            const SizedBox(height: 20),

            // App Section
            _buildSectionCard(AppLocalizations.of(context)!.aboutApp, [
              _buildOptionTile(
                Icons.help,
                AppLocalizations.of(context)!.helpSupport,
                AppLocalizations.of(context)!.helpSupportSubtitle,
                Colors.teal,
                _handleHelpSupport,
              ),
              _buildOptionTile(
                Icons.star,
                AppLocalizations.of(context)!.rateApp,
                AppLocalizations.of(context)!.rateAppSubtitle,
                Colors.amber,
                _handleRateApp,
              ),
              _buildOptionTile(
                Icons.info,
                AppLocalizations.of(context)!.about,
                AppLocalizations.of(context)!.aboutSubtitle,
                Colors.grey,
                () {
                  // About section is currently disabled
                },
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(158, 158, 158, 0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _buildOptionTile(
    IconData icon,
    String title,
    String subtitle,
    Color iconColor,
    VoidCallback onTap, {
    bool isPremiumFeature = false,
  }) {
    // Check premium status to show lock icon if needed
    final isPremium = Provider.of<PremiumService>(context).isPremium;
    final showLock = isPremiumFeature && !isPremium;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                      if (showLock) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.lock, size: 14, color: Colors.amber),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey[400], size: 24),
          ],
        ),
      ),
    );
  }

  void _checkPremiumAndNavigate(
    BuildContext context,
    VoidCallback navigationCallback,
  ) {
    final premiumService = Provider.of<PremiumService>(context, listen: false);
    if (premiumService.isPremium) {
      navigationCallback();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const PremiumScreen()),
      ).then((result) {
        if (result == true) {
          // Premium activated
        }
      });
    }
  }

  Future<void> _handleHelpSupport() async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'earntabapp@gmail.com',
      queryParameters: {'subject': 'EarnTab Help & Support'},
    );
    try {
      if (await canLaunchUrl(emailLaunchUri)) {
        await launchUrl(emailLaunchUri);
      } else {
        throw 'No email client found';
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Could not launch email client. Please email us at earntabapp@gmail.com',
          ),
          action: SnackBarAction(
            label: 'Copy',
            onPressed: () {
              Clipboard.setData(
                const ClipboardData(text: 'earntabapp@gmail.com'),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Email address copied to clipboard.'),
                ),
              );
            },
          ),
        ),
      );
    }
  }

  Future<void> _handleRateApp() async {
    try {
      final canRequestReview = await _inAppReview.isAvailable();
      if (canRequestReview) {
        await _inAppReview.requestReview();
        return;
      }

      if (AppStrings.appStoreId.isNotEmpty) {
        await _inAppReview.openStoreListing(appStoreId: AppStrings.appStoreId);
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'App Store ID is not configured in app_strings.dart. Please set appStoreId to redirect to App Store.',
            ),
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open rating screen: $e')),
      );
    }
  }

  Widget _buildNotificationTile() {
    return InkWell(
      onTap: _handleNotificationPermission,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Color.fromRGBO(255, 152, 0, 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.notifications,
                color: Colors.orange,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context)!.notifications,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _notificationPermissionGranted
                        ? AppLocalizations.of(context)!.notificationsEnabled
                        : AppLocalizations.of(
                            context,
                          )!.tapToEnableNotifications,
                    style: TextStyle(
                      fontSize: 14,
                      color: _notificationPermissionGranted
                          ? Colors.green[600]
                          : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                if (_notificationPermissionGranted)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      AppLocalizations.of(context)!.enabled,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.green[700],
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right, color: Colors.grey[400], size: 24),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleNotificationPermission() async {
    if (_notificationPermissionGranted) {
      // Show current status
      _showNotificationStatusDialog();
    } else {
      // Request permission
      final status = await Permission.notification.request();
      setState(() {
        _notificationPermissionGranted = status.isGranted;
      });

      if (!mounted) return;

      if (status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.notificationsEnabledSuccess,
            ),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.notificationPermissionDenied,
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  void _showNotificationStatusDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.notifications_active, color: Colors.green, size: 24),
            SizedBox(width: 8),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '✅ ${AppLocalizations.of(context)!.notificationsEnabled}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              AppLocalizations.of(context)!.youWillReceive,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Text('• ${AppLocalizations.of(context)!.dailyShiftReminders}'),
            Text('• ${AppLocalizations.of(context)!.goalProgressUpdates}'),
            Text(
              '• ${AppLocalizations.of(context)!.plannedShiftNotifications}',
            ),
            Text('• ${AppLocalizations.of(context)!.restDayMessages}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.close),
          ),
        ],
      ),
    );
  }
}
