import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/app_layout.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/local_database.dart';
import '../../data/models/presentation.dart';
import '../../services/document_service.dart';
import '../../state/editor_controller.dart';
import '../../state/presentation_controller.dart';

class HomeHubScreen extends StatefulWidget {
  const HomeHubScreen({super.key});

  @override
  State<HomeHubScreen> createState() => _HomeHubScreenState();
}

class _HomeHubScreenState extends State<HomeHubScreen> {
  List<SavedDeckInfo> _savedDecks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDecks();
  }

  void _loadDecks() {
    setState(() {
      _savedDecks = LocalDeckStorage.getSavedDecks();
      _loading = false;
    });
  }

  void _openDeck(
    BuildContext context,
    SavedDeckInfo deck,
    WidgetRef ref,
  ) async {
    Presentation? presentation;
    try {
      presentation = await DocumentService.openRecent(deck.id);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open the presentation: $error')),
      );
      return;
    }
    if (!context.mounted) return;
    if (presentation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This presentation has no readable file data. '
            'Open the original file instead.',
          ),
        ),
      );
      return;
    }
    ref
        .read(presentationControllerProvider.notifier)
        .loadPresentation(presentation);
    ref.read(editorControllerProvider.notifier).resetForLoadedPresentation();
    context.go('/editor');
  }

  void _startBlankPresentation(BuildContext context, WidgetRef ref) {
    ref.read(presentationControllerProvider.notifier).createBlankDeck();
    ref.read(editorControllerProvider.notifier).resetForLoadedPresentation();
    context.go('/editor');
  }

  Future<void> _pickAndOpenFile(BuildContext context, WidgetRef ref) async {
    try {
      final presentation = await DocumentService.open();
      if (presentation == null || !context.mounted) return;
      ref
          .read(presentationControllerProvider.notifier)
          .loadPresentation(presentation);
      ref.read(editorControllerProvider.notifier).resetForLoadedPresentation();
      context.go('/editor');
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open the presentation: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        if (useMobileLayout(context)) {
          return _buildMobile(context, ref);
        }
        return _buildDesktop(context, ref);
      },
    );
  }

  Widget _buildMobile(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.mainButton,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Center(
                        child: Text(
                          'P',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'ISPC POWER POINT',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const Text(
                    'Your presentations',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Create a new deck or continue where you left off.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF6B6B6B)),
                  ),
                  const SizedBox(height: 16),
                  _mobilePrimaryCard(context, ref),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _mobileActionTile(
                          icon: Icons.add_box_outlined,
                          title: 'New',
                          subtitle: 'Blank deck',
                          onTap: () => _startBlankPresentation(context, ref),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _mobileActionTile(
                          icon: Icons.folder_open_outlined,
                          title: 'Open',
                          subtitle: 'From device',
                          onTap: () => _pickAndOpenFile(context, ref),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _mobileActionTile(
                          icon: Icons.grid_view_rounded,
                          title: 'Templates',
                          subtitle: 'Start with a look',
                          onTap: () => context.go('/template-gallery'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _mobileActionTile(
                          icon: Icons.tune,
                          title: 'Settings',
                          subtitle: 'Editor options',
                          onTap: () => context.go('/settings'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Recent',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (_savedDecks.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            LocalDeckStorage.clearAllDecks();
                            _loadDecks();
                          },
                          child: const Text('Clear'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_savedDecks.isEmpty)
                    _mobileEmptyRecent(context, ref)
                  else
                    ..._savedDecks.map(
                      (deck) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _mobileRecentTile(context, deck, ref),
                      ),
                    ),
                  const SizedBox(height: 24),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mobilePrimaryCard(BuildContext context, WidgetRef ref) {
    return Material(
      color: AppColors.mainButton,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _startBlankPresentation(context, ref),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.add, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'New presentation',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Start from a blank slide',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE4E4E4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.mainButton, size: 24),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: Color(0xFF777777)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileEmptyRecent(BuildContext context, WidgetRef ref) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE4E4E4)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.description_outlined,
            size: 44,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 10),
          const Text(
            'No recent presentations',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          const SizedBox(height: 4),
          const Text(
            'Decks you create, open or save appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Color(0xFF888888)),
          ),
        ],
      ),
    );
  }

  Widget _mobileRecentTile(
    BuildContext context,
    SavedDeckInfo deck,
    WidgetRef ref,
  ) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openDeck(context, deck, ref),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE4E4E4)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0ED),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.slideshow_rounded,
                  color: Color(0xFFD32F2F),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      deck.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${deck.modifiedFormatted} • ${deck.slideCount} slides • ${deck.sizeFormatted}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF777777),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: Color(0xFFAAAAAA),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesktop(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Row(
        children: [
          // Left Navigation Strip
          Container(
            width: 240,
            color: const Color(0xFFF3F3F3),
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.mainButton,
                        borderRadius: BorderRadius.circular(6.0),
                      ),
                      child: const Center(
                        child: Text(
                          'P',
                          style: TextStyle(
                            fontFamily: 'Segoe UI',
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'ISPC POWER POINT',
                      style: TextStyle(
                        fontFamily: 'Segoe UI',
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                _buildNavItem(Icons.home, 'Home', true, () {}),
                _buildNavItem(
                  Icons.add_box_outlined,
                  'New',
                  false,
                  () => context.go('/template-gallery'),
                ),
                _buildNavItem(
                  Icons.folder_open_outlined,
                  'Open',
                  false,
                  () => _pickAndOpenFile(context, ref),
                ),

                const Divider(height: 32, color: Color(0xFFE5E5E5)),

                _buildNavItem(
                  Icons.style_outlined,
                  'Templates',
                  false,
                  () => context.go('/template-gallery'),
                ),
                _buildNavItem(
                  Icons.settings_outlined,
                  'Settings',
                  false,
                  () => context.go('/settings'),
                ),

                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFE0E0E0)),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 14,
                        backgroundColor: Color(0xFFD32F2F),
                        child: Text(
                          'U',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Local workspace',
                          style: TextStyle(
                            fontFamily: 'Segoe UI',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Main Content Area
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Row: New / Quick Start Cards
                  const Text(
                    'New',
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      // Blank presentation card
                      _buildQuickStartCard(
                        title: 'Blank Presentation',
                        subtitle: 'Start from scratch',
                        color: Colors.white,
                        borderColor: const Color(0xFFCCCCCC),
                        icon: Icons.add,
                        onTap: () => _startBlankPresentation(context, ref),
                      ),
                      const SizedBox(width: 16),
                      _buildQuickStartCard(
                        title: 'Template Gallery',
                        subtitle: 'Explore templates',
                        color: const Color(0xFFFAFAFA),
                        borderColor: const Color(0xFFE0E0E0),
                        icon: Icons.grid_view_rounded,
                        onTap: () => context.go('/template-gallery'),
                      ),
                      const SizedBox(width: 16),
                      _buildQuickStartCard(
                        title: 'Open Existing',
                        subtitle: 'Browse local files',
                        color: const Color(0xFFFAFAFA),
                        borderColor: const Color(0xFFE0E0E0),
                        icon: Icons.folder_open,
                        onTap: () => _pickAndOpenFile(context, ref),
                      ),
                    ],
                  ),

                  const SizedBox(height: 36),

                  // Recent Files Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Recent',
                        style: TextStyle(
                          fontFamily: 'Segoe UI',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_savedDecks.isNotEmpty)
                        TextButton.icon(
                          onPressed: () {
                            LocalDeckStorage.clearAllDecks();
                            _loadDecks();
                          },
                          icon: const Icon(
                            Icons.delete_sweep_outlined,
                            size: 16,
                            color: Color(0xFF888888),
                          ),
                          label: const Text(
                            'Clear recent',
                            style: TextStyle(
                              color: Color(0xFF888888),
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _savedDecks.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.description_outlined,
                                  size: 56,
                                  color: Colors.grey.shade300,
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'No recent presentations',
                                  style: TextStyle(
                                    fontFamily: 'Segoe UI',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF666666),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Presentations you create or save will show up here.',
                                  style: TextStyle(
                                    fontFamily: 'Segoe UI',
                                    fontSize: 13,
                                    color: Color(0xFF999999),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                ElevatedButton.icon(
                                  onPressed: () =>
                                      _startBlankPresentation(context, ref),
                                  icon: const Icon(Icons.add, size: 16),
                                  label: const Text('New Presentation'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.mainButton,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            itemCount: _savedDecks.length,
                            separatorBuilder: (_, _) => const Divider(
                              height: 1,
                              color: Color(0xFFEEEEEE),
                            ),
                            itemBuilder: (context, index) {
                              final deck = _savedDecks[index];
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                leading: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF0ED),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(0xFFFFCDD2),
                                    ),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.slideshow_rounded,
                                      color: Color(0xFFD32F2F),
                                      size: 22,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  deck.name,
                                  style: const TextStyle(
                                    fontFamily: 'Segoe UI',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Text(
                                  'Modified: ${deck.modifiedFormatted} • ${deck.slideCount} slides • ${deck.sizeFormatted}',
                                  style: const TextStyle(
                                    fontFamily: 'Segoe UI',
                                    fontSize: 12,
                                    color: Color(0xFF777777),
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      deck.status,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.green.shade700,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.chevron_right,
                                      size: 18,
                                      color: Color(0xFF999999),
                                    ),
                                  ],
                                ),
                                onTap: () => _openDeck(context, deck, ref),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    String label,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        tileColor: isSelected ? const Color(0xFFE5E5E5) : Colors.transparent,
        dense: true,
        leading: Icon(
          icon,
          size: 18,
          color: isSelected ? AppColors.mainButton : const Color(0xFF555555),
        ),
        title: Text(
          label,
          style: TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? AppColors.mainButton : const Color(0xFF333333),
          ),
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _buildQuickStartCard({
    required String title,
    required String subtitle,
    required Color color,
    required Color borderColor,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 180,
        height: 120,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, size: 28, color: AppColors.mainButton),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 11,
                    color: Color(0xFF777777),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
