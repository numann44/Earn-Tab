import 'package:earn_tab/core/extensions/number_extension.dart';
import 'package:earn_tab/core/utils/currency_utils.dart';
import 'package:earn_tab/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CurrencyUtils', () {
    test('formats amounts and percentages', () {
      expect(CurrencyUtils.format(1250.5), r'$1250.50');
      expect(CurrencyUtils.formatWithSeparator(1250.5), r'$1,250.50');
      expect(CurrencyUtils.calculatePercentage(25, 200), 12.5);
    });

    test('handles zero hours without dividing by zero', () {
      expect(CurrencyUtils.calculateHourlyEarnings(150, 0), 0);
      expect(CurrencyUtils.calculateHourlyEarnings(150, 10), 15);
    });
  });

  group('Number extensions', () {
    test('rounds to the requested decimal precision', () {
      expect(12.3456.roundToDecimal(2), 12.35);
      expect(12.3456.roundToDecimal(3), 12.346);
    });

    test('clamps values as doubles', () {
      expect(12.0.clampTo(0, 10), 10.0);
      expect((-2.0).clampTo(0, 10), 0.0);
    });
  });

  group('Validators', () {
    test('accepts a valid email and rejects malformed input', () {
      expect(Validators.email('numan@example.com'), isNull);
      expect(Validators.email('not-an-email'), isNotNull);
    });

    test('requires positive numeric values', () {
      expect(Validators.positiveNumber('15.5'), isNull);
      expect(Validators.positiveNumber('0'), isNotNull);
      expect(Validators.positiveNumber('-3'), isNotNull);
    });
  });
}
