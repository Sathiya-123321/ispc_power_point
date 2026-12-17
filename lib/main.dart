import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

import 'app.dart';
import 'data/local/local_database.dart';
import 'features/start/android_splash_screen.dart';
import 'state/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isAndroid) {
    runApp(const AndroidSplashScreen());
    return;
  }
  await Hive.initFlutter();
  await LocalDeckStorage.init();
  await SettingsController.initialize();
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    // Fit the window inside the usable desktop area.
    final display = await screenRetriever.getPrimaryDisplay();
    final workArea = display.visibleSize ?? display.size;
    final windowSize = Size(
      math.min(1366.0, workArea.width),
      math.min(768.0, workArea.height),
    );
    final windowOptions = WindowOptions(
      size: windowSize,
      minimumSize: windowSize,
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      title: 'ISPC POWER POINT',
      titleBarStyle: TitleBarStyle.hidden,
      windowButtonVisibility: false,
    );
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }
  runApp(const ProviderScope(child: MyApp()));
}
