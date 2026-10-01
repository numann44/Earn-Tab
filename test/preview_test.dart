import 'package:earn_tab/preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'all four preview screens render without Firebase or store setup',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const EarnTabPreview());
      await tester.pumpAndSettle();
      expect(find.text('PREVIEW · SAMPLE DATA'), findsOneWidget);
      expect(tester.takeException(), isNull);
      for (var index = 1; index < 4; index++) {
        await tester.tap(find.byType(NavigationDestination).at(index));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          index,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
}
