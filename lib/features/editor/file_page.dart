import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/responsive/app_layout.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/local_database.dart';
import '../../services/document_service.dart';
import '../../services/export/pdf_exporter.dart';
import '../../services/remote_control_service.dart';
import '../../state/editor_controller.dart';
import '../../state/presentation_controller.dart';
import '../../state/ribbon_controller.dart';
import '../../state/settings_controller.dart';
import '../export/export_dialog.dart';

const _sectionIcons = <String, IconData>{
  'Home': Icons.home_outlined,
  'New': Icons.note_add_outlined,
  'Open': Icons.folder_open_outlined,
  'Recent': Icons.history,
  'Save': Icons.save_outlined,
  'Save As': Icons.save_as_outlined,
  'Print': Icons.print_outlined,
  'Share': Icons.share_outlined,
  'Export': Icons.ios_share_outlined,
  'Account': Icons.person_outline,
  'Options': Icons.settings_outlined,
};

class FilePage extends ConsumerWidget {
  const FilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ribbon = ref.watch(ribbonControllerProvider);
    final ribbonNotifier = ref.read(ribbonControllerProvider.notifier);
    final presentation = ref.watch(presentationControllerProvider);
    final section = ribbon.fileSection;

    void back() => ribbonNotifier.backFromFile();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;
        if (isMobile) {
          // Settings/Options is a desktop backstage page. Keep it out of the
          // phone navigation and fall back to Home if it was left selected
          // before rotating/shrinking the window.
          final hideOptions = isMobilePlatform;
          final visibleSections = hideOptions
              ? kFileSections.where((item) => item != 'Options').toList()
              : kFileSections;
          final activeSection = hideOptions && section == 'Options'
              ? 'Home'
              : section;
          return Container(
            color: AppColors.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        onPressed: back,
                        icon: const Icon(
                          Icons.arrow_back,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          activeSection,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => context.go('/home'),
                        icon: const Icon(
                          Icons.exit_to_app,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  height: 46,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceMuted,
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final item in visibleSections)
                          _NavItem(
                            label: item,
                            icon: _sectionIcons[item] ?? Icons.chevron_right,
                            selected: item == activeSection,
                            onTap: () => ribbonNotifier.setFileSection(item),
                          ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 140),
                    child: _sectionBody(context, ref, activeSection, back),
                  ),
                ),
              ],
            ),
          );
        }
        final hideOptions = isMobilePlatform;
        final activeSection = hideOptions && section == 'Options'
            ? 'Home'
            : section;
        return Container(
          color: AppColors.surface,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 216,
                child: _BackstageNav(
                  activeSection: activeSection,
                  showOptions: !hideOptions,
                  presentationTitle: presentation.title,
                  onSectionSelected: ribbonNotifier.setFileSection,
                  onBack: back,
                  onClose: () => context.go('/home'),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _BackstageHeader(title: activeSection, onBack: back),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 140),
                        child: _sectionBody(context, ref, activeSection, back),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionBody(
    BuildContext context,
    WidgetRef ref,
    String section,
    VoidCallback back,
  ) {
    switch (section) {
      case 'New':
        return _NewSection(onDone: back);
      case 'Open':
        return _OpenSection(onDone: back);
      case 'Recent':
        return const _RecentSection();
      case 'Save':
        return const _SaveSection(saveAs: false);
      case 'Save As':
        return const _SaveSection(saveAs: true);
      case 'Print':
        return const _PrintSection();
      case 'Share':
        return const _ShareSection();
      case 'Export':
        return const _ExportSection();
      case 'Account':
        return const _AccountSection();
      case 'Options':
        return const _OptionsSection();
      case 'Home':
      default:
        return _HomeSection(
          onNavigate: ref
              .read(ribbonControllerProvider.notifier)
              .setFileSection,
        );
    }
  }
}

class _BackstageNav extends StatelessWidget {
  final String activeSection;
  final bool showOptions;
  final String presentationTitle;
  final ValueChanged<String> onSectionSelected;
  final VoidCallback onBack;
  final VoidCallback onClose;

  const _BackstageNav({
    required this.activeSection,
    this.showOptions = true,
    required this.presentationTitle,
    required this.onSectionSelected,
    required this.onBack,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceMuted,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
              child: Row(
                children: [
                  InkWell(
                    onTap: onBack,
                    borderRadius: BorderRadius.circular(4),
                    hoverColor: AppColors.surfaceAlt,
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(
                        Icons.arrow_back,
                        color: AppColors.textSecondary,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'File',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Segoe UI',
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 6),
            for (final section in kFileSections)
              if (showOptions || section != 'Options')
                _NavItem(
                  label: section,
                  icon: _sectionIcons[section] ?? Icons.chevron_right,
                  selected: section == activeSection,
                  onTap: () => onSectionSelected(section),
                ),
            const Spacer(),
            const Divider(height: 1, color: AppColors.border),
            Material(
              color: Colors.transparent,
              child: ListTile(
                dense: true,
                leading: const Icon(
                  Icons.exit_to_app,
                  color: AppColors.textSecondary,
                  size: 16,
                ),
                title: const Text(
                  'Close',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                onTap: onClose,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Text(
                presentationTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textTertiary,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      hoverColor: AppColors.surfaceAlt,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? AppColors.accentTint : Colors.transparent,
          border: Border(
            left: BorderSide(
              color: selected ? AppColors.accent : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? AppColors.accent : AppColors.textSecondary,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.accent : AppColors.textSecondary,
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                fontFamily: 'Segoe UI',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackstageHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;

  const _BackstageHeader({required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onBack,
            borderRadius: BorderRadius.circular(4),
            hoverColor: AppColors.surfaceAlt,
            child: const Padding(
              padding: EdgeInsets.all(5),
              child: Icon(Icons.arrow_back, color: AppColors.accent, size: 20),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
              fontFamily: 'Segoe UI',
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_done_outlined,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                SizedBox(width: 5),
                Text(
                  'Local workspace',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    fontFamily: 'Segoe UI',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget _infoCard({required String title, required List<Widget> children}) {
  return Card(
    elevation: 0,
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(6),
      side: const BorderSide(color: AppColors.border),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.accent,
              fontFamily: 'Segoe UI',
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    ),
  );
}

Widget _infoRow(String label, String value) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 4),
  child: Row(
    children: [
      SizedBox(
        width: 120,
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ),
      Expanded(
        child: Text(
          value,
          style: const TextStyle(fontSize: 12, color: AppColors.text),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  ),
);

Widget _primaryButton({
  required String label,
  required VoidCallback onPressed,
  IconData? icon,
  bool primary = true,
}) {
  final style = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(0, 34)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    ),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
  );
  if (!primary) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon ?? Icons.arrow_forward, size: 16),
      label: Text(label),
      style: style,
    );
  }
  return FilledButton.icon(
    onPressed: onPressed,
    icon: Icon(icon ?? Icons.arrow_forward, size: 16),
    label: Text(label),
    style: style,
  );
}

class _HomeSection extends ConsumerWidget {
  final ValueChanged<String> onNavigate;
  const _HomeSection({required this.onNavigate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pres = ref.watch(presentationControllerProvider);
    final recent = LocalDeckStorage.getSavedDecks().take(5).toList();
    final isMobile = useMobileLayout(context);

    final mainColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Good to go',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            fontFamily: 'Segoe UI',
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Manage your presentation and continue where you left off.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _primaryButton(
              label: 'New',
              icon: Icons.note_add,
              onPressed: () => onNavigate('New'),
            ),
            _primaryButton(
              label: 'Open',
              icon: Icons.folder_open,
              primary: false,
              onPressed: () => onNavigate('Open'),
            ),
            _primaryButton(
              label: 'Save',
              icon: Icons.save,
              primary: false,
              onPressed: () => onNavigate('Save'),
            ),
            _primaryButton(
              label: 'Export',
              icon: Icons.ios_share,
              primary: false,
              onPressed: () => onNavigate('Export'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _infoCard(
          title: 'Presentation information',
          children: [
            _infoRow('Name', pres.title),
            _infoRow('Slides', '${pres.slides.length}'),
            _infoRow('Theme', pres.themeName),
            _infoRow(
              'File',
              pres.filePath.isEmpty ? 'Not saved yet' : pres.filePath,
            ),
          ],
        ),
      ],
    );

    final recentCard = _infoCard(
      title: 'Recent presentations',
      children: recent.isEmpty
          ? const [
              Text(
                'No recent presentations yet.',
                style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
              ),
            ]
          : recent
                .map(
                  (d) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.slideshow_outlined,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    title: Text(d.name, style: const TextStyle(fontSize: 12)),
                    subtitle: Text(
                      d.modifiedFormatted,
                      style: const TextStyle(fontSize: 10),
                    ),
                    onTap: () => onNavigate('Recent'),
                  ),
                )
                .toList(),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [mainColumn, const SizedBox(height: 24), recentCard],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: mainColumn),
                const SizedBox(width: 24),
                Expanded(flex: 2, child: recentCard),
              ],
            ),
    );
  }
}

class _NewSection extends ConsumerWidget {
  final VoidCallback onDone;
  const _NewSection({required this.onDone});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(presentationControllerProvider.notifier);
    final editorNotifier = ref.read(editorControllerProvider.notifier);

    void create({required String title, Color? accent, Color? background}) {
      notifier.createDeckFromTemplate(
        title: title,
        category: accent == null ? 'Office' : 'Custom',
        accentColor: accent,
        backgroundColor: background,
        fontFamily: 'Segoe UI',
      );
      editorNotifier.resetForLoadedPresentation();
      onDone();
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Wrap(
        spacing: 18,
        runSpacing: 18,
        children: [
          _TemplateCard(
            title: 'Blank presentation',
            color: Colors.white,
            accent: const Color(0xFF4472C4),
            onTap: () => create(title: 'Presentation1'),
          ),
          _TemplateCard(
            title: 'Office theme',
            color: const Color(0xFFF7FAFD),
            accent: const Color(0xFFD24726),
            onTap: () => create(
              title: 'Office Presentation',
              accent: const Color(0xFFD24726),
            ),
          ),
          _TemplateCard(
            title: 'Blue accent',
            color: const Color(0xFFEFF5FC),
            accent: const Color(0xFF2F75B5),
            onTap: () => create(
              title: 'Blue Presentation',
              accent: const Color(0xFF2F75B5),
            ),
          ),
          _TemplateCard(
            title: 'Green accent',
            color: const Color(0xFFF1F8F2),
            accent: const Color(0xFF548235),
            onTap: () => create(
              title: 'Green Presentation',
              accent: const Color(0xFF548235),
            ),
          ),
        ],
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  final String title;
  final Color color;
  final Color accent;
  final VoidCallback onTap;

  const _TemplateCard({
    required this.title,
    required this.color,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 190,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 100,
              color: color,
              child: Stack(
                children: [
                  Positioned(
                    left: 14,
                    top: 16,
                    right: 14,
                    child: Container(height: 8, color: accent),
                  ),
                  Positioned(
                    left: 14,
                    top: 34,
                    right: 48,
                    child: Container(
                      height: 5,
                      color: accent.withValues(alpha: 0.45),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    bottom: 16,
                    child: Container(
                      width: 60,
                      height: 22,
                      color: accent.withValues(alpha: 0.25),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpenSection extends ConsumerStatefulWidget {
  final VoidCallback onDone;
  const _OpenSection({required this.onDone});

  @override
  ConsumerState<_OpenSection> createState() => _OpenSectionState();
}

class _OpenSectionState extends ConsumerState<_OpenSection> {
  bool _isOpening = false;

  Future<void> _open() async {
    if (_isOpening) return;
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(presentationControllerProvider.notifier);
    final editorNotifier = ref.read(editorControllerProvider.notifier);

    setState(() => _isOpening = true);
    try {
      final deck = await DocumentService.open();
      if (!mounted) return;
      if (deck == null) {
        setState(() => _isOpening = false);
        return;
      }
      notifier.loadPresentation(deck);
      editorNotifier.resetForLoadedPresentation();
      widget.onDone();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Opened ${deck.title}'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isOpening = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e is FormatException ? e.message : 'Could not open file: $e',
          ),
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {

    return SingleChildScrollView(
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Open a presentation',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Browse for a PowerPoint (.pptx) file on this device.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          if (_isOpening)
            const Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Text(
                  'Opening presentation...',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
            )
          else
            _primaryButton(
              label: useMobileLayout(context)
                  ? 'Browse this device'
                  : 'Browse this PC',
              icon: Icons.folder_open,
              onPressed: _open,
            ),
          const SizedBox(height: 24),
          const _RecentList(limit: 8),
        ],
      ),
    );
  }
}

class _RecentSection extends StatelessWidget {
  const _RecentSection();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Recent',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 16),
          const _RecentList(limit: 30),
        ],
      ),
    );
  }
}

class _RecentList extends ConsumerWidget {
  final int limit;
  const _RecentList({this.limit = 8});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decks = LocalDeckStorage.getSavedDecks().take(limit).toList();
    if (decks.isEmpty) {
      return const Text(
        'No recent presentations yet.',
        style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
      );
    }
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(presentationControllerProvider.notifier);
    final editorNotifier = ref.read(editorControllerProvider.notifier);

    return Column(
      children: decks.map((d) {
        return Card(
          elevation: 0,
          shape: const RoundedRectangleBorder(
            side: BorderSide(color: AppColors.border),
          ),
          child: ListTile(
            dense: true,
            leading: const Icon(
              Icons.slideshow_outlined,
              color: AppColors.textSecondary,
            ),
            title: Text(d.name, style: const TextStyle(fontSize: 12)),
            subtitle: Text(
              '${d.modifiedFormatted} â€¢ ${d.slideCount} slides â€¢ ${d.sizeFormatted}',
              style: const TextStyle(fontSize: 10),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, size: 16),
              tooltip: 'Remove from Recent',
              onPressed: () async {
                await LocalDeckStorage.deleteDeck(d.id);
                messenger.showSnackBar(
                  const SnackBar(content: Text('Removed from Recent')),
                );
              },
            ),
            onTap: () async {
              try {
                final deck = await DocumentService.openRecent(d.id);
                if (deck == null) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('This item has no saved file data.'),
                    ),
                  );
                  return;
                }
                notifier.loadPresentation(deck);
                editorNotifier.resetForLoadedPresentation();
                ref.read(ribbonControllerProvider.notifier).backFromFile();
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Could not open presentation: $e'),
                  ),
                );
              }
            },
          ),
        );
      }).toList(),
    );
  }
}

class _SaveSection extends ConsumerWidget {
  final bool saveAs;
  const _SaveSection({required this.saveAs});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pres = ref.watch(presentationControllerProvider);
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(presentationControllerProvider.notifier);

    Future<void> save() async {
      final saved = await DocumentService.save(pres, saveAs: saveAs);
      if (saved == null) return; // user cancelled: no false success message
      notifier.markSaved(saved);
      messenger.showSnackBar(
        SnackBar(content: Text('Saved ${saved.title} to ${saved.filePath}')),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            saveAs ? 'Save As' : 'Save',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w400),
          ),
          const SizedBox(height: 12),
          _infoCard(
            title: 'Document',
            children: [
              _infoRow('Name', pres.title),
              _infoRow('Slides', '${pres.slides.length}'),
              _infoRow(
                'Location',
                pres.filePath.isEmpty ? 'Not saved yet' : pres.filePath,
              ),
              _infoRow(
                'Last saved',
                pres.lastSavedAt == null
                    ? 'Never'
                    : pres.lastSavedAt!.toLocal().toString(),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _primaryButton(
            label: saveAs
                ? 'Choose location and save'
                : (pres.filePath.isEmpty ? 'Save presentation' : 'Save'),
            icon: Icons.save,
            onPressed: save,
          ),
          if (!saveAs && pres.filePath.isNotEmpty) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => ref
                  .read(ribbonControllerProvider.notifier)
                  .setFileSection('Save As'),
              icon: const Icon(Icons.save_as_outlined, size: 16),
              label: const Text('Save a copy as...'),
            ),
          ],
        ],
      ),
    );
  }
}

class _PrintSection extends ConsumerWidget {
  const _PrintSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pres = ref.watch(presentationControllerProvider);
    final messenger = ScaffoldMessenger.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Print',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 12),
          _infoCard(
            title: 'Print settings',
            children: [
              _infoRow('Printer', 'System print dialog'),
              _infoRow('Slides', '${pres.slides.length}'),
              _infoRow('Layout', 'Full page slides'),
              _infoRow(
                'Orientation',
                pres.slideBackground == Colors.white
                    ? 'Landscape'
                    : 'Landscape',
              ),
            ],
          ),
          const SizedBox(height: 20),
          _primaryButton(
            label: 'Print...',
            icon: Icons.print,
            onPressed: () async {
              try {
                await DocumentService.print(pres);
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Print failed: $e')),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

class _ShareSection extends ConsumerStatefulWidget {
  const _ShareSection();

  @override
  ConsumerState<_ShareSection> createState() => _ShareSectionState();
}

class _ShareSectionState extends ConsumerState<_ShareSection> {
  final RemoteControlService _service = RemoteControlService();
  bool _running = false;
  String _error = '';

  @override
  void dispose() {
    _service.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Share',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Start a local presentation link that a phone can open to control the slide show.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          if (!_running)
            _primaryButton(
              label: 'Start sharing',
              icon: Icons.share,
              onPressed: () async {
                try {
                  await _service.start();
                  setState(() {
                    _running = true;
                    _error = '';
                  });
                } catch (e) {
                  setState(() => _error = 'Could not start: $e');
                }
              },
            )
          else
            Wrap(
              spacing: 20,
              runSpacing: 16,
              crossAxisAlignment: WrapCrossAlignment.start,
              children: [
                QrImageView(
                  data: _service.httpUrl,
                  version: QrVersions.auto,
                  size: 132,
                ),
                SizedBox(
                  width: useMobileLayout(context) ? 300 : 420,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _service.httpUrl,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pairing code: ${_service.pairingCode}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      StreamBuilder<int>(
                        stream: _service.connectionCounts,
                        initialData: _service.connectionCount,
                        builder: (_, snap) => Text(
                          'Connected devices: ${snap.data ?? 0}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: _service.httpUrl),
                              );
                              messenger.showSnackBar(
                                const SnackBar(content: Text('Link copied')),
                              );
                            },
                            icon: const Icon(Icons.copy, size: 15),
                            label: const Text('Copy link'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              await _service.stop();
                              setState(() => _running = false);
                            },
                            icon: const Icon(Icons.stop, size: 15),
                            label: const Text('Stop sharing'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExportSection extends StatelessWidget {
  const _ExportSection();

  @override
  Widget build(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Export',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Save a copy in another format.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          Consumer(
            builder: (context, ref, _) {
              final pres = ref.watch(presentationControllerProvider);
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _primaryButton(
                    label: 'PowerPoint (.pptx)',
                    icon: Icons.slideshow_outlined,
                    onPressed: () async {
                      final saved = await DocumentService.save(
                        pres,
                        saveAs: true,
                      );
                      if (saved != null) {
                        ref
                            .read(presentationControllerProvider.notifier)
                            .markSaved(saved);
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('PowerPoint file saved'),
                          ),
                        );
                      }
                    },
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      if (isMobilePlatform) {
                        try {
                          final location = await DocumentService.exportPdf(
                            pres,
                          );
                          if (location != null) {
                            messenger.showSnackBar(
                              const SnackBar(content: Text('PDF saved')),
                            );
                          }
                        } catch (e) {
                          messenger.showSnackBar(
                            SnackBar(content: Text('PDF export failed: $e')),
                          );
                        }
                        return;
                      }
                      final path = await PdfExporter().savePdf(pres);
                      messenger.showSnackBar(
                        SnackBar(content: Text('PDF saved to $path')),
                      );
                      await launchUrl(Uri.file(path));
                    },
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                    label: const Text('PDF Document'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => showDialog(
                      context: context,
                      builder: (_) => const ExportDialog(),
                    ),
                    icon: const Icon(Icons.more_horiz, size: 16),
                    label: const Text('More formats...'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AccountSection extends StatelessWidget {
  const _AccountSection();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Account',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 16),
          _infoCard(
            title: 'Local profile',
            children: [
              _infoRow('Account', 'Local user'),
              _infoRow('Storage', 'This device'),
              _infoRow('Status', 'Ready'),
            ],
          ),
        ],
      ),
    );
  }
}

class _OptionsSection extends ConsumerWidget {
  const _OptionsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Options',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 14),
          _infoCard(
            title: 'Editor',
            children: [
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Show grid on slides',
                  style: TextStyle(fontSize: 12),
                ),
                value: settings.showGrid,
                onChanged: (v) => notifier.setShowGrid(v),
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Snap objects to grid',
                  style: TextStyle(fontSize: 12),
                ),
                value: settings.snapToGrid,
                onChanged: (v) => notifier.setSnapToGrid(v),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _infoCard(
            title: 'Save',
            children: [
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'AutoSave local backup',
                  style: TextStyle(fontSize: 12),
                ),
                value: settings.autosaveEnabled,
                onChanged: (v) => notifier.setAutosaveEnabled(v),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('Every', style: TextStyle(fontSize: 12)),
                  const SizedBox(width: 8),
                  DropdownButton<int>(
                    value: settings.autosaveSeconds,
                    items: const [
                      DropdownMenuItem(value: 15, child: Text('15 seconds')),
                      DropdownMenuItem(value: 30, child: Text('30 seconds')),
                      DropdownMenuItem(value: 60, child: Text('1 minute')),
                      DropdownMenuItem(value: 180, child: Text('3 minutes')),
                    ],
                    onChanged: (v) {
                      if (v != null) notifier.setAutosaveSeconds(v);
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
