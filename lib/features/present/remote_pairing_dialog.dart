// lib/features/present/remote_pairing_dialog.dart
// Dialog that starts the RemoteControlService and shows a QR code + pairing
// code so a phone can connect wirelessly.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../services/remote_control_service.dart';

/// Shows the pairing dialog.  The service is started on open and stopped on
/// close, so callers don't need to manage its lifecycle.
Future<void> showRemotePairingDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _RemotePairingDialog(),
  );
}

class _RemotePairingDialog extends StatefulWidget {
  const _RemotePairingDialog();

  @override
  State<_RemotePairingDialog> createState() => _RemotePairingDialogState();
}

class _RemotePairingDialogState extends State<_RemotePairingDialog> {
  final _service = RemoteControlService();

  bool _serverStarted = false;
  bool _serverError = false;
  int _deviceCount = 0;
  StreamSubscription<int>? _countSub;

  @override
  void initState() {
    super.initState();
    _startServer();
  }

  Future<void> _startServer() async {
    try {
      await _service.start();
      _countSub = _service.connectionCounts.listen((count) {
        if (mounted) setState(() => _deviceCount = count);
      });
      if (mounted) setState(() => _serverStarted = true);
    } catch (_) {
      if (mounted) setState(() => _serverError = true);
    }
  }

  @override
  void dispose() {
    _countSub?.cancel();
    _service.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Title ──────────────────────────────────────────────────
              const Text(
                'Connect Your Phone',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Segoe UI',
                ),
              ),
              const SizedBox(height: 24),

              if (_serverError) ...[
                const Icon(
                  Icons.wifi_off,
                  size: 56,
                  color: AppColors.textTertiary,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Remote control unavailable on this network.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textTertiary,
                    fontSize: 15,
                    fontFamily: 'Segoe UI',
                  ),
                ),
              ] else if (!_serverStarted) ...[
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                const Text(
                  'Starting server…',
                  style: TextStyle(
                    fontFamily: 'Segoe UI',
                    color: AppColors.textTertiary,
                  ),
                ),
              ] else ...[
                // ── QR code ──────────────────────────────────────────────
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(25),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(12),
                  child: QrImageView(
                    data: _service.httpUrl,
                    version: QrVersions.auto,
                    size: 200,
                  ),
                ),
                const SizedBox(height: 20),

                // ── Pairing code ─────────────────────────────────────────
                Text(
                  _service.pairingCode,
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 10,
                    fontFamily: 'Segoe UI',
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),

                // ── URL hint ─────────────────────────────────────────────
                SelectableText(
                  'Or open ${_service.httpUrl} in your phone browser',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontFamily: 'Segoe UI',
                  ),
                ),
                const SizedBox(height: 20),

                // ── Connection status ────────────────────────────────────
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _deviceCount == 0
                      ? const Row(
                          key: ValueKey('waiting'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Waiting for connection…',
                              style: TextStyle(
                                color: Colors.grey,
                                fontFamily: 'Segoe UI',
                              ),
                            ),
                          ],
                        )
                      : Row(
                          key: const ValueKey('connected'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check_circle,
                              color: Colors.green,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Connected! $_deviceCount device${_deviceCount > 1 ? 's' : ''}',
                              style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'Segoe UI',
                              ),
                            ),
                          ],
                        ),
                ),
              ],

              const SizedBox(height: 28),

              // ── Close button ─────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
