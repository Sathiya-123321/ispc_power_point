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
      'Animations',
      'Slide Show',
      'Review',
      'View',
    ];

    return Container(
      height: 36,
      color: AppColors.tabRow,
      padding: const EdgeInsets.only(left: 8.0, right: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ...standardTabs.map((tab) {
            final bool isActive = ribbonState.activeTab == tab;
            return _TabItem(
              title: tab,
              isActive: isActive,
              onTap: () => ribbonNotifier.setTab(tab),
            );
          }),

          // Contextual tabs in orange-red
          if (ribbonState.contextualTab == ContextualTab.pictureFormat)
            _ContextualTabItem(
              title: 'Picture Format',
              isActive: ribbonState.activeTab == 'Picture Format',
              onTap: () => ribbonNotifier.setTab('Picture Format'),
            ),
          if (ribbonState.contextualTab == ContextualTab.tableDesign)
            _ContextualTabItem(
              title: 'Table Design',
              isActive: ribbonState.activeTab == 'Table Design',
              onTap: () => ribbonNotifier.setTab('Table Design'),
            ),
          if (ribbonState.contextualTab == ContextualTab.slideMaster)
            _ContextualTabItem(
              title: 'Slide Master',
              isActive: ribbonState.activeTab == 'Slide Master',
              onTap: () => ribbonNotifier.setTab('Slide Master'),
            ),
        ],
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  final String title;
  final bool isActive;
  final VoidCallback onTap;

  const _TabItem({
    required this.title,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 30,
        margin: const EdgeInsets.only(right: 2.0),
        padding: const EdgeInsets.symmetric(horizontal: 14.0),
        decoration: BoxDecoration(
          color: isActive ? AppColors.activeTab : Colors.transparent,
          border: isActive
              ? const Border(
                  top: BorderSide(color: AppColors.tabBorder, width: 1.0),
                  left: BorderSide(color: AppColors.tabBorder, width: 1.0),
                  right: BorderSide(color: AppColors.tabBorder, width: 1.0),
                )
              : null,
          borderRadius: isActive ? const BorderRadius.vertical(top: Radius.circular(3.0)) : null,
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          style: TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 12.5,
            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
            color: isActive ? AppColors.mainButton : AppColors.text,
          ),
        ),
      ),
    );
  }
}

class _ContextualTabItem extends StatelessWidget {
  final String title;
  final bool isActive;
  final VoidCallback onTap;

  const _ContextualTabItem({
    required this.title,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 30,
        margin: const EdgeInsets.only(left: 4.0, right: 2.0),
        padding: const EdgeInsets.symmetric(horizontal: 12.0),
        decoration: BoxDecoration(
          color: isActive ? AppColors.activeTab : const Color(0xFFFDE8E1),
          border: Border.all(
            color: AppColors.selectedOrange,
            width: 1.0,
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(3.0)),
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: AppColors.mainButton,
          ),
        ),
      ),
    );
  }
}
