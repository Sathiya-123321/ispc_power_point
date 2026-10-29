import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';
import '../../core/theme/app_colors.dart';
import '../../state/presentation_controller.dart';

class TitleBar extends ConsumerWidget {
  const TitleBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presentation = ref.watch(presentationControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);

    return Container(
      height: 40,
      padding: const EdgeInsets.only(left: 10, right: 0),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFC4CAD3), width: 1.0),
        ),
      ),
      child: Row(
        children: [
          // Left: App Logo & Quick Access Toolbar
          GestureDetector(
            onTap: () {},
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: AppColors.mainButton,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Center(
                child: Text(
                  'P',
                  style: TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Save Button
          IconButton(
            icon: const Icon(Icons.save_outlined, size: 16),
            tooltip: 'Save (Ctrl+S)',
            splashRadius: 14,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Presentation saved!'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),

          // Undo Button
          IconButton(
            icon: const Icon(Icons.undo, size: 16),
            tooltip: 'Undo (Ctrl+Z)',
            splashRadius: 14,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            onPressed: presNotifier.canUndo ? () => presNotifier.undo() : null,
          ),

          // Redo Button
          IconButton(
            icon: const Icon(Icons.redo, size: 16),
            tooltip: 'Redo (Ctrl+Y)',
            splashRadius: 14,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            onPressed: presNotifier.canRedo ? () => presNotifier.redo() : null,
          ),

          const SizedBox(width: 12),

          // Centered Title
          Expanded(
            child: Center(
              child: Text(
                presentation.title,
                style: const TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),

          // Windows Control Buttons (Minimize, Maximize, Close)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _WindowButton(
                icon: Icons.remove,
                onPressed: () async {
                  await windowManager.minimize();
                },
              ),
              _WindowButton(
                icon: Icons.crop_square,
                onPressed: () async {
                  final isMaximized = await windowManager.isMaximized();
                  if (isMaximized) {
                    await windowManager.unmaximize();
                  } else {
                    await windowManager.maximize();
                  }
                },
              ),
              _WindowButton(
                icon: Icons.close,
                isClose: true,
                onPressed: () async {
                  await windowManager.close();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WindowButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final bool isClose;

  const _WindowButton({
    required this.icon,
    required this.onPressed,
    this.isClose = false,
  });

  @override
  State<_WindowButton> createState() => _WindowButtonState();
}

class _WindowButtonState extends State<_WindowButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    Color bg = Colors.transparent;
    Color iconColor = const Color(0xFF555555);

    if (_isHovered) {
      if (widget.isClose) {
        bg = const Color(0xFFE81123);
        iconColor = Colors.white;
      } else {
        bg = const Color(0xFFE5E5E5);
      }
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: Container(
          width: 44,
          height: 38,
          color: bg,
          child: Center(
            child: Icon(widget.icon, size: 15, color: iconColor),
          ),
        ),
      ),
    );
  }
}
