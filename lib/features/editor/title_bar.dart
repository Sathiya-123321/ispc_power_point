import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../state/presentation_controller.dart';
import '../../state/ribbon_controller.dart';
import '../../services/document_service.dart';

class TitleBar extends ConsumerWidget {
  const TitleBar({super.key});

  Future<void> _handleSave(BuildContext context, WidgetRef ref) async {
    final pres = ref.read(presentationControllerProvider);
    final saved = await DocumentService.save(pres);
    if (saved == null || !context.mounted) return;
    ref.read(presentationControllerProvider.notifier).markSaved(saved);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Saved ${saved.title} to ${saved.filePath}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleSaveAs(BuildContext context, WidgetRef ref) async {
    final pres = ref.read(presentationControllerProvider);
    final saved = await DocumentService.save(pres, saveAs: true);
    if (saved == null || !context.mounted) return;
    ref.read(presentationControllerProvider.notifier).markSaved(saved);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Saved as ${saved.filePath}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleOpen(BuildContext context, WidgetRef ref) async {
    final deck = await DocumentService.open();
    if (deck == null || !context.mounted) return;
    ref.read(presentationControllerProvider.notifier).loadPresentation(deck);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Opened ${deck.title}')));
  }

  void _handleNew(BuildContext context, WidgetRef ref) {
    ref.read(presentationControllerProvider.notifier).createBlankDeck();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Created new blank presentation')),
    );
  }

  void _openBackstage(WidgetRef ref, [String section = 'Home']) {
    final ribbon = ref.read(ribbonControllerProvider.notifier);
    ribbon.setTab('File');
    ribbon.setFileSection(section);
  }

  void _handleClose(BuildContext context) {
    context.go('/home');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presentation = ref.watch(presentationControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);

    return Container(
      height: 40,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1.0)),
      ),
      child: Stack(
        children: [
          // The empty parts of the title bar move the native window.
          const Positioned.fill(
            child: DragToMoveArea(child: SizedBox.expand()),
          ),

          Positioned(
            left: 8,
            top: 0,
            bottom: 0,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                PopupMenuButton<String>(
                  tooltip: 'File',
                  offset: const Offset(0, 34),
                  color: AppColors.surface,
                  surfaceTintColor: Colors.transparent,
                  elevation: 10,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  onSelected: (val) {
                    switch (val) {
                      case 'file':
                        _openBackstage(ref);
                        break;
                      case 'new':
                        _handleNew(context, ref);
                        break;
                      case 'open':
                        _handleOpen(context, ref);
                        break;
                      case 'save':
                        _handleSave(context, ref);
                        break;
                      case 'save_as':
                        _handleSaveAs(context, ref);
                        break;
                      case 'close':
                        _handleClose(context);
                        break;
                    }
                  },
                  itemBuilder: (ctx) => [
                    _fileMenuItem('file', Icons.description_outlined, 'File'),
                    const PopupMenuDivider(height: 9),
                    _fileMenuItem(
                      'new',
                      Icons.note_add_outlined,
                      'New',
                      shortcut: 'Ctrl+N',
                    ),
                    _fileMenuItem(
                      'open',
                      Icons.folder_open_outlined,
                      'Open',
                      shortcut: 'Ctrl+O',
                    ),
                    _fileMenuItem(
                      'save',
                      Icons.save_outlined,
                      'Save',
                      shortcut: 'Ctrl+S',
                    ),
                    _fileMenuItem(
                      'save_as',
                      Icons.save_as_outlined,
                      'Save As...',
                    ),
                    const PopupMenuDivider(height: 9),
                    _fileMenuItem(
                      'close',
                      Icons.close,
                      'Close',
                      destructive: true,
                    ),
                  ],
                  child: Container(
                    width: 28,
                    height: 28,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'P',
                      style: TextStyle(
                        fontFamily: AppTextStyles.interfaceFontFamily,
                        fontSize: 15,
                        height: 1.0,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                // Quick Access Toolbar
                _QuickAccessButton(
                  icon: Icons.save_outlined,
                  tooltip: 'Save (Ctrl+S)',
                  onPressed: () => _handleSave(context, ref),
                ),
                _QuickAccessButton(
                  icon: Icons.undo,
                  tooltip: 'Undo (Ctrl+Z)',
                  onPressed: presNotifier.canUndo
                      ? () => presNotifier.undo()
                      : null,
                ),
                _QuickAccessButton(
                  icon: Icons.redo,
                  tooltip: 'Redo (Ctrl+Y)',
                  onPressed: presNotifier.canRedo
                      ? () => presNotifier.redo()
                      : null,
                ),
                Container(
                  width: 1,
                  height: 18,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  color: AppColors.border,
                ),
              ],
            ),
          ),

          // Document title, centred like PowerPoint's title bar.
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 230),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          presentation.title,
                          style: const TextStyle(
                            fontFamily: AppTextStyles.interfaceFontFamily,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                            height: 1.0,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (presentation.isMarkedFinal) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentTint,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.accentBorder),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_outline,
                                size: 11,
                                color: AppColors.accent,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Final',
                                style: TextStyle(
                                  fontFamily: AppTextStyles.interfaceFontFamily,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Windows caption buttons
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _WindowButton(
                  icon: Icons.remove,
                  tooltip: 'Minimize',
                  onPressed: () async {
                    await windowManager.minimize();
                  },
                ),
                _WindowButton(
                  icon: Icons.crop_square,
                  tooltip: 'Maximize',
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
                  tooltip: 'Close',
                  isClose: true,
                  onPressed: () async {
                    await windowManager.close();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static PopupMenuItem<String> _fileMenuItem(
    String value,
    IconData icon,
    String label, {
    String? shortcut,
    bool destructive = false,
  }) {
    final Color color = destructive ? const Color(0xFFC42B1C) : AppColors.text;
    return PopupMenuItem<String>(
      value: value,
      height: 32,
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: destructive
                ? const Color(0xFFC42B1C)
                : AppColors.textSecondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: AppTextStyles.interfaceFontFamily,
                fontSize: 12.5,
                color: color,
              ),
            ),
          ),
          if (shortcut != null)
            Text(
              shortcut,
              style: const TextStyle(
                fontFamily: AppTextStyles.interfaceFontFamily,
                fontSize: 11,
                color: AppColors.textTertiary,
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickAccessButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _QuickAccessButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  State<_QuickAccessButton> createState() => _QuickAccessButtonState();
}

class _QuickAccessButtonState extends State<_QuickAccessButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.onPressed != null;
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: enabled ? (_) => setState(() => _isHovered = true) : null,
        onExit: enabled ? (_) => setState(() => _isHovered = false) : null,
        child: GestureDetector(
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            width: 28,
            height: 28,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: _isHovered && enabled
                  ? AppColors.surfaceAlt
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Icon(
              widget.icon,
              size: 16,
              color: enabled ? AppColors.textSecondary : AppColors.disabled,
            ),
          ),
        ),
      ),
    );
  }
}

class _WindowButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool isClose;

  const _WindowButton({
    required this.icon,
    required this.tooltip,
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
    Color iconColor = AppColors.textSecondary;

    if (_isHovered) {
      if (widget.isClose) {
        bg = const Color(0xFFC42B1C);
        iconColor = Colors.white;
      } else {
        bg = AppColors.surfaceAlt;
        iconColor = AppColors.text;
      }
    }

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          onTap: widget.onPressed,
          child: Container(
            width: 46,
            height: 39,
            color: bg,
            child: Center(child: Icon(widget.icon, size: 14, color: iconColor)),
          ),
        ),
      ),
    );
  }
}
