import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../state/ribbon_controller.dart';

class TabRow extends ConsumerWidget {
  const TabRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ribbonState = ref.watch(ribbonControllerProvider);
    final ribbonNotifier = ref.read(ribbonControllerProvider.notifier);

    const standardTabs = [
      'File',
      'Home',
      'Insert',
      'Design',
      'Transitions',
      'Animations',
      'Slide Show',
      'Record',
      'Review',
      'View',
      'Help',
    ];

    final contextualTabs = <String>[
      if (ribbonState.contextualTab == ContextualTab.pictureFormat)
        'Picture Format',
      if (ribbonState.contextualTab == ContextualTab.tableDesign)
        'Table Design',
      if (ribbonState.contextualTab == ContextualTab.slideMaster)
        'Slide Master',
    ];

    return Container(
      height: 34,
      decoration: const BoxDecoration(
        color: AppColors.tabRow,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(width: 4),
            ...standardTabs.map(
              (tab) => _TabItem(
                title: tab,
                isActive: ribbonState.activeTab == tab,
                onTap: () => ribbonNotifier.setTab(tab),
                isFileTab: tab == 'File',
              ),
            ),
            if (contextualTabs.isNotEmpty) ...[
              Container(
                width: 1,
                height: 16,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                alignment: Alignment.center,
                child: const ColoredBox(color: AppColors.border),
              ),
              ...contextualTabs.map(
                (tab) => _TabItem(
                  title: tab,
                  isActive: ribbonState.activeTab == tab,
                  onTap: () => ribbonNotifier.setTab(tab),
                  isContextual: true,
                ),
              ),
            ],
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

class _TabItem extends StatefulWidget {
  final String title;
  final bool isActive;
  final VoidCallback onTap;
  final bool isContextual;
  final bool isFileTab;

  const _TabItem({
    required this.title,
    required this.isActive,
    required this.onTap,
    this.isContextual = false,
    this.isFileTab = false,
  });

  @override
  State<_TabItem> createState() => _TabItemState();
}

class _TabItemState extends State<_TabItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final bool active = widget.isActive;
    final bool contextual = widget.isContextual;

    final Color textColor = contextual || (widget.isFileTab && active)
        ? AppColors.accent
        : AppColors.text;

    final Color background = active
        ? (contextual ? AppColors.accentTint : AppColors.surface)
        : _isHovered
        ? AppColors.surfaceAlt
        : Colors.transparent;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          margin: EdgeInsets.only(
            left: contextual ? 2 : 0,
            right: contextual ? 2 : 0,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: background,
            border: active
                ? const Border(
                    bottom: BorderSide(color: AppColors.accent, width: 2),
                  )
                : const Border(
                    bottom: BorderSide(color: Colors.transparent, width: 2),
                  ),
          ),
          alignment: Alignment.center,
          child: Text(
            widget.title,
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 12.5,
              height: 1.0,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}
