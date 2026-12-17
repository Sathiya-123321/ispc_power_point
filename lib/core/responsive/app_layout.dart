import 'dart:io' show Platform;

import 'package:flutter/widgets.dart';

/// True on form-factor mobile platforms. The Windows/Linux/macOS desktop UI is
/// intentionally never routed through the mobile branches.
bool get isMobilePlatform => Platform.isAndroid || Platform.isIOS;

bool get isDesktopPlatform =>
    Platform.isWindows || Platform.isLinux || Platform.isMacOS;

/// Widget tests and web builds run without a phone platform; fall back to the
/// available width so compact layouts can still be exercised.
bool useMobileLayout(BuildContext context) {
  if (isMobilePlatform) return true;
  if (isDesktopPlatform) return false;
  return MediaQuery.sizeOf(context).width < 700;
}

/// A bottom sheet occupies at most this fraction of the screen height. It is
/// used to keep dialogs and editing panels inside the visible phone viewport.
double mobileSheetHeight(BuildContext context, {double fraction = 0.82}) {
  final media = MediaQuery.of(context);
  final available =
      media.size.height - media.padding.top - media.padding.bottom;
  return available * fraction;
}
