import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/shift.dart';
import '../models/expense.dart';
import '../l10n/app_localizations.dart';

class UsdConverterScreen extends StatefulWidget {
  final List<Shift> allShifts;
  final List<Expense> allExpenses;

  const UsdConverterScreen({
    super.key,
    required this.allShifts,
    required this.allExpenses,
  });

  @override
  State<UsdConverterScreen> createState() => _UsdConverterScreenState();
}

class _UsdConverterScreenState extends State<UsdConverterScreen> {
  final TextEditingController _amountController = TextEditingController();
  double _convertedAmount = 0.0;
  double _currentExchangeRate = 29.85; // Fallback rate
  bool _isLoading = false;
  double _totalNetEarnings = 0.0;
  DateTime? _lastUpdated;
  bool _isUsingCachedRate = false;
  bool _isUsdToTry = true; // true = USD to TRY, false = TRY to USD

  @override
  void initState() {
    super.initState();
    _calculateTotalNetEarnings();
    _loadCachedRate();
    _amountController.addListener(_convertCurrency);
  }

  void _calculateTotalNetEarnings() {
    double totalEarnings = widget.allShifts.fold(
      0.0,
      (total, shift) => total + shift.totalEarnings,
    );
    double totalExpenses = widget.allExpenses.fold(
      0.0,
      (total, expense) => total + expense.amount,
    );
    _totalNetEarnings = totalEarnings - totalExpenses;
  }

  Future<void> _loadCachedRate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedRate = prefs.getDouble('cached_exchange_rate');
      final lastUpdatedMillis = prefs.getInt('last_updated');

      if (cachedRate != null && lastUpdatedMillis != null) {
        setState(() {
          _currentExchangeRate = cachedRate;
          _lastUpdated = DateTime.fromMillisecondsSinceEpoch(lastUpdatedMillis);
          _isUsingCachedRate = true;
        });
        _convertCurrency();
      }
    } catch (e) {
      debugPrint('Error loading cached rate: $e');
    }

    // Try to fetch new rate
    _fetchExchangeRate();
  }

  Future<void> _cacheExchangeRate(double rate) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('cached_exchange_rate', rate);
      await prefs.setInt('last_updated', DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      debugPrint('Error caching exchange rate: $e');
    }
  }

  Future<void> _fetchExchangeRate() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Using a free API for USD/TRY exchange rate
      final response = await http
          .get(
            Uri.parse('https://api.exchangerate-api.com/v4/latest/USD'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final rates = data['rates'] as Map<String, dynamic>;
        final newRate = rates['TRY']?.toDouble() ?? 29.85;

        // Cache the new rate
        await _cacheExchangeRate(newRate);

        setState(() {
          _currentExchangeRate = newRate;
          _lastUpdated = DateTime.now();
          _isLoading = false;
          _isUsingCachedRate = false;
        });

        _convertCurrency();
      } else {
        throw Exception('Failed to load exchange rate');
      }
    } catch (e) {
      debugPrint('Error fetching exchange rate: $e');
      // Keep cached/default rate and show appropriate message
      setState(() {
        _isLoading = false;
        _isUsingCachedRate = _lastUpdated != null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _lastUpdated != null
                  ? AppLocalizations.of(context)!.usingCachedRate
                  : AppLocalizations.of(context)!.usingDefaultRate,
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  void _convertCurrency() {
    final amount = double.tryParse(_amountController.text) ?? 0.0;
    setState(() {
      if (_isUsdToTry) {
        // USD to TRY
        _convertedAmount = amount * _currentExchangeRate;
      } else {
        // TRY to USD
        _convertedAmount = amount / _currentExchangeRate;
      }
    });
  }

  void _swapCurrencies() {
    setState(() {
      _isUsdToTry = !_isUsdToTry;
      // Clear the input when swapping
      _amountController.clear();
      _convertedAmount = 0.0;
    });
  }

  void _setMaxAmount() {
    if (_isUsdToTry) {
      // USD to TRY mode: Put USD amount in input
      _amountController.text = _totalNetEarnings.toStringAsFixed(2);
    } else {
      // TRY to USD mode: Convert USD earnings to TRY for input
      final tryAmount = _totalNetEarnings * _currentExchangeRate;
      _amountController.text = tryAmount.toStringAsFixed(2);
    }
    _convertCurrency();
  }

  String _formatDate(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.usdConverter),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: GestureDetector(
        onTap: () {
          // Dismiss keyboard when tapping outside of text fields
          FocusScope.of(context).unfocus();
        },
        child: Container(
          color: Colors.grey[50],
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Main converter card
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Color.fromRGBO(158, 158, 158, 0.1),
                        spreadRadius: 1,
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        // Input amount section
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(context)!.amountToConvert,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                // Amount input field
                                Expanded(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.grey[100],
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: TextField(
                                      controller: _amountController,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      decoration: const InputDecoration(
                                        hintText: '0',
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.all(16),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // From Currency
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        _isUsdToTry ? '🇺🇸' : '🇹🇷',
                                        style: const TextStyle(fontSize: 20),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _isUsdToTry ? 'USD' : 'TRY',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // Max button
                                GestureDetector(
                                  onTap: _setMaxAmount,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Color.fromRGBO(76, 175, 80, 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Color.fromRGBO(76, 175, 80, 0.3),
                                      ),
                                    ),
                                    child: Text(
                                      AppLocalizations.of(context)!.max,
                                      style: const TextStyle(
                                        color: Colors.green,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),

                        // Swap icon
                        GestureDetector(
                          onTap: _swapCurrencies,
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Color.fromRGBO(33, 150, 243, 0.1),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Color.fromRGBO(33, 150, 243, 0.3),
                              ),
                            ),
                            child: const Icon(
                              Icons.swap_vert,
                              color: Colors.blue,
                              size: 24,
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Converted amount section
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(context)!.convertedAmount,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                // Converted amount display
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[100],
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      _convertedAmount.toStringAsFixed(2),
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // To Currency
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        _isUsdToTry ? '🇹🇷' : '🇺🇸',
                                        style: const TextStyle(fontSize: 20),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _isUsdToTry ? 'TRY' : 'USD',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Current exchange rate
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _isUsingCachedRate
                        ? Color.fromRGBO(255, 152, 0, 0.1)
                        : Color.fromRGBO(33, 150, 243, 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _isUsingCachedRate
                            ? AppLocalizations.of(context)!.cachedRate
                            : AppLocalizations.of(context)!.currentRate,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: _isUsingCachedRate
                              ? Colors.orange
                              : Colors.blue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '1 USD = ${_currentExchangeRate.toStringAsFixed(4)} TRY',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _isUsingCachedRate
                                  ? Colors.orange
                                  : Colors.blue,
                            ),
                          ),
                          if (_isLoading) ...[
                            const SizedBox(width: 8),
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.blue,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (_isUsingCachedRate && _lastUpdated != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          AppLocalizations.of(
                            context,
                          )!.lastUpdated(_formatDate(_lastUpdated!)),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.orange[600],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Current net earnings clickable
                GestureDetector(
                  onTap: _setMaxAmount,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Color.fromRGBO(76, 175, 80, 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Color.fromRGBO(76, 175, 80, 0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          AppLocalizations.of(context)!.currentAmount,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '\$${_totalNetEarnings.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppLocalizations.of(
                            context,
                          )!.allTimeNetEarningsTapToUse,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(),

                // Refresh button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _fetchExchangeRate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                AppLocalizations.of(context)!.updatingRate,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            AppLocalizations.of(context)!.updateExchangeRate,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
