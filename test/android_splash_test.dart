import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispc_power_point/features/start/android_splash_screen.dart';

void main() {
  testWidgets('Android splash shows the ISPC brand logo and app name', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2408);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AndroidSplashScreen());
    await tester.pump();

    expect(find.text('ISPC POWER POINT'), findsOneWidget);
    expect(find.text('Presentations'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint &&
            widget.painter.runtimeType.toString() == '_IspcLogoPainter',
      ),
      findsOneWidget,
    );

    // The splash keeps its brand content while initialization is in flight
    // (the spinner is intentionally continuous, so do not pumpAndSettle).
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('ISPC POWER POINT'), findsOneWidget);
    expect(find.text('Presentations'), findsOneWidget);
  });
}
