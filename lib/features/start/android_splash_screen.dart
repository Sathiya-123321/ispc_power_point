import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../app.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/local_database.dart';
import '../../state/settings_controller.dart';

/// Branded splash screen shown on Android while local storage and settings
/// initialize, then transitions directly into [MyApp].
///
/// The native launch theme draws the same white surface and centered 108dp
/// logo, so the handoff from the Android window to Flutter's first frame is
/// seamless and never flashes a blank white screen.
class AndroidSplashScreen extends StatefulWidget {
  const AndroidSplashScreen({super.key});

  @override
  State<AndroidSplashScreen> createState() => _AndroidSplashScreenState();
}

class _AndroidSplashScreenState extends State<AndroidSplashScreen> {
  bool _initialized = false;
  bool _initializing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    if (_initializing) return;
    _initializing = true;
    if (_error != null && mounted) {
      setState(() {
        _error = null;
      });
    }
    try {
      await Future.wait<void>([
        _initializeLocalStorage(),
        SettingsController.initialize(),
      ]);
      if (!mounted) return;
      setState(() {
        _initialized = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      _initializing = false;
    }
  }

  Future<void> _initializeLocalStorage() async {
    await Hive.initFlutter();
    await LocalDeckStorage.init();
  }

  @override
  Widget build(BuildContext context) {
    if (_initialized) {
      return const ProviderScope(child: MyApp());
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.surface,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'ISPC POWER POINT',
        home: Scaffold(
          backgroundColor: AppColors.surface,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final shortestSide = constraints.biggest.shortestSide;
                final iconSize = (shortestSide * 0.24).clamp(84.0, 120.0);
                final titleFontSize = (shortestSide * 0.055).clamp(18.0, 24.0);
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: iconSize,
                          height: iconSize,
                          child: const CustomPaint(painter: _IspcLogoPainter()),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'ISPC PowerPoint',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: titleFontSize,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: AppColors.text,
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 24),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 300),
                            child: Text(
                              'Could not initialize the app.\n$_error',
                              textAlign: TextAlign.center,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.red.shade700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _initializeApp,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.refresh, size: 18),
                            label: const Text('Retry'),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws the ISPC brand mark with the exact geometry used by the native
/// `drawable/ispc_logo.xml` vector (108 x 108 viewport).
class _IspcLogoPainter extends CustomPainter {
  const _IspcLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 108.0;
    canvas.save();
    canvas.scale(scale, scale);

    final brandPaint = Paint()
      ..color = AppColors.accent
      ..isAntiAlias = true;
    final whitePaint = Paint()
      ..color = Colors.white
      ..isAntiAlias = true;

    final outer = Path()
      ..moveTo(34, 8)
      ..lineTo(74, 8)
      ..cubicTo(88.36, 8, 100, 19.64, 100, 34)
      ..lineTo(100, 74)
      ..cubicTo(100, 88.36, 88.36, 100, 74, 100)
      ..lineTo(34, 100)
      ..cubicTo(19.64, 100, 8, 88.36, 8, 74)
      ..lineTo(8, 34)
      ..cubicTo(8, 19.64, 19.64, 8, 34, 8)
      ..close();
    canvas.drawPath(outer, brandPaint);

    final letterP = Path()
      ..moveTo(36, 29)
      ..lineTo(55, 29)
      ..cubicTo(66.5, 29, 75, 36.5, 75, 46)
      ..cubicTo(75, 55.5, 66.5, 63, 55, 63)
      ..lineTo(49, 63)
      ..lineTo(49, 79)
      ..lineTo(36, 79)
      ..close();
    canvas.drawPath(letterP, whitePaint);

    final counter = Path()
      ..moveTo(49, 41)
      ..lineTo(49, 52)
      ..lineTo(54, 52)
      ..cubicTo(58, 52, 61, 49.5, 61, 46.5)
      ..cubicTo(61, 43.5, 58, 41, 54, 41)
      ..close();
    canvas.drawPath(counter, brandPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _IspcLogoPainter oldDelegate) => false;
}
