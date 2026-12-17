import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispc_power_point/app.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: MyApp()));

    // The test environment uses the wide Ahem font, which can overflow fixed
    // width ribbon controls that fit with the real system fonts. Ignore only
    // layout-overflow reports; surface any other startup exception.
    Object? error;
    while ((error = tester.takeException()) != null) {
      expect(
        error.toString(),
        contains('overflowed'),
        reason: 'Unexpected exception during app startup',
      );
    }

    expect(find.byType(MyApp), findsOneWidget);
  });
}
