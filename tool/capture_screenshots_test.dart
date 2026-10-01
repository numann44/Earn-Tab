import 'dart:io';

import 'package:earn_tab/preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Run with --update-goldens and SCREENSHOT_FONT pointing to Roboto-Regular.ttf
/// in the Flutter SDK's bin/cache/artifacts/material_fonts directory.
void main() {
  setUpAll(() async {
    const fontPath = String.fromEnvironment('SCREENSHOT_FONT');
    if (fontPath.isEmpty) {
      throw StateError('Set SCREENSHOT_FONT; see docs/DEVELOPMENT.md.');
    }
    final bytes = File(fontPath).readAsBytesSync();
    for (final family in ['Roboto', 'Ahem']) {
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  const names = ['home', 'expenses', 'shifts', 'statistics'];
  for (var index = 0; index < names.length; index++) {
    testWidgets('capture ${names[index]} using real application widgets', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('capture'),
          child: EarnTabPreview(initialScreen: index),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const ValueKey('capture')),
        matchesGoldenFile('../docs/images/${names[index]}.png'),
      );
    });
  }
}
