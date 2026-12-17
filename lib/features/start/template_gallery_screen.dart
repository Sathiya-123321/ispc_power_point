import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/app_layout.dart';
import '../../core/theme/app_colors.dart';
import '../../state/presentation_controller.dart';

class TemplateItem {
  final String id;
  final String name;
  final String category;
  final String description;
  final Color bgColor;
  final Color accentColor;
  final String font;

  const TemplateItem({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.bgColor,
    required this.accentColor,
    required this.font,
  });
}

class TemplateGalleryScreen extends StatefulWidget {
  const TemplateGalleryScreen({super.key});

  @override
  State<TemplateGalleryScreen> createState() => _TemplateGalleryScreenState();
}

class _TemplateGalleryScreenState extends State<TemplateGalleryScreen> {
  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'School',
    'Business',
    'Pitch',
    'Report',
    'Student',
  ];

  final List<TemplateItem> _templates = const [
    TemplateItem(
      id: 'blank',
      name: 'Blank Presentation',
      category: 'All',
      description: 'Start with a clean slate and default layout',
      bgColor: Colors.white,
      accentColor: Color(0xFFD32F2F),
      font: 'Calibri',
    ),
    TemplateItem(
      id: 'business_executive',
      name: 'Executive Business Review',
      category: 'Business',
      description:
          'Clean modern corporate slides for quarterly business reviews',
      bgColor: Color(0xFF0F172A),
      accentColor: Color(0xFF38BDF8),
      font: 'Segoe UI',
    ),
    TemplateItem(
      id: 'school_science',
      name: 'Science & Discovery',
      category: 'School',
      description: 'Vibrant educational layout with room for diagrams and labs',
      bgColor: Color(0xFF064E3B),
      accentColor: Color(0xFF34D399),
      font: 'Arial',
    ),
    TemplateItem(
      id: 'pitch_deck',
      name: 'Startup Pitch Deck',
      category: 'Pitch',
      description: 'High-impact investor deck structure with bold headings',
      bgColor: Color(0xFF1E1B4B),
      accentColor: Color(0xFF818CF8),
      font: 'Segoe UI',
    ),
    TemplateItem(
      id: 'annual_report',
      name: 'Annual Financial Report',
      category: 'Report',
      description:
          'Structured layout for charts, metrics and balance highlights',
      bgColor: Color(0xFF18181B),
      accentColor: Color(0xFFFBBF24),
      font: 'Cambria',
    ),
    TemplateItem(
      id: 'student_thesis',
      name: 'Thesis & Defense Pack',
      category: 'Student',
      description: 'Academic presentation with research sections and citations',
      bgColor: Color(0xFF1E293B),
      accentColor: Color(0xFFA5B4FC),
      font: 'Times New Roman',
    ),
    TemplateItem(
      id: 'school_history',
      name: 'World History Lecture',
      category: 'School',
      description:
          'Classic antique styling with warm accents for history talks',
      bgColor: Color(0xFF451A03),
      accentColor: Color(0xFFFDE68A),
      font: 'Georgia',
    ),
    TemplateItem(
      id: 'business_minimal',
      name: 'Minimalist Clean Deck',
      category: 'Business',
      description: 'Black and white aesthetic with generous white space',
      bgColor: Color(0xFFFAFAFA),
      accentColor: Color(0xFF27272A),
      font: 'Segoe UI',
    ),
  ];

  List<TemplateItem> get _filteredTemplates {
    if (_selectedCategory == 'All') return _templates;
    return _templates
        .where((t) => t.category == _selectedCategory || t.id == 'blank')
        .toList();
  }

  void _useTemplate(
    BuildContext context,
    TemplateItem template,
    WidgetRef ref,
  ) {
    if (template.id == 'blank') {
      ref
          .read(presentationControllerProvider.notifier)
          .createBlankDeck(title: 'Presentation1');
    } else {
      ref
          .read(presentationControllerProvider.notifier)
          .createDeckFromTemplate(
            title: '${template.name} - ISPC POWER POINT',
            category: template.category,
            backgroundColor: template.bgColor,
            accentColor: template.accentColor,
            fontFamily: template.font,
          );
    }
    context.go('/editor');
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final isMobile = useMobileLayout(context);
        return Scaffold(
          backgroundColor: const Color(0xFFF3F3F3),
          body: SafeArea(
            child: Column(
              children: [
                // Header
                Container(
                  height: 56,
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 6 : 24),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFE5E5E5)),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, size: 20),
                        onPressed: () => context.go('/home'),
                        tooltip: 'Back to Home',
                      ),
                      if (!isMobile) ...[
                        const SizedBox(width: 8),
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppColors.mainButton,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Center(
                            child: Text(
                              'P',
                              style: TextStyle(
                                fontFamily: 'Segoe UI',
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 4),
                      const Expanded(
                        child: Text(
                          'Template Gallery',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Segoe UI',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (isMobile)
                        IconButton(
                          tooltip: 'Blank Presentation',
                          onPressed: () {
                            ref
                                .read(presentationControllerProvider.notifier)
                                .createBlankDeck();
                            context.go('/editor');
                          },
                          icon: const Icon(
                            Icons.add,
                            color: AppColors.mainButton,
                          ),
                        )
                      else
                        OutlinedButton.icon(
                          onPressed: () {
                            ref
                                .read(presentationControllerProvider.notifier)
                                .createBlankDeck();
                            context.go('/editor');
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Blank Presentation'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.mainButton,
                            side: BorderSide(color: AppColors.mainButton),
                          ),
                        ),
                    ],
                  ),
                ),

                // Category chips
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 12 : 24,
                    vertical: isMobile ? 8 : 12,
                  ),
                  color: Colors.white,
                  child: isMobile
                      ? SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(children: _categoryChips()),
                        )
                      : Row(children: _categoryChips()),
                ),

                // Grid of templates
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(isMobile ? 12 : 24),
                    child: GridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: isMobile ? 2 : 4,
                        crossAxisSpacing: isMobile ? 12 : 18,
                        mainAxisSpacing: isMobile ? 12 : 18,
                        childAspectRatio: isMobile ? 1.0 : 1.15,
                      ),
                      itemCount: _filteredTemplates.length,
                      itemBuilder: (context, index) {
                        final t = _filteredTemplates[index];
                        final isBlank = t.id == 'blank';

                        return Card(
                          elevation: 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(
                              color: isBlank
                                  ? AppColors.mainButton
                                  : const Color(0xFFE0E0E0),
                              width: isBlank ? 1.5 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _useTemplate(context, t, ref),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Slide preview thumbnail
                                Expanded(
                                  flex: 3,
                                  child: Container(
                                    color: t.bgColor,
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          height: 8,
                                          width: 100,
                                          decoration: BoxDecoration(
                                            color: t.accentColor,
                                            borderRadius: BorderRadius.circular(
                                              2,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Container(
                                          height: 4,
                                          width: 60,
                                          decoration: BoxDecoration(
                                            color: t.accentColor.withAlpha(120),
                                            borderRadius: BorderRadius.circular(
                                              2,
                                            ),
                                          ),
                                        ),
                                        if (isBlank) ...[
                                          const SizedBox(height: 12),
                                          const Center(
                                            child: Text(
                                              'Click to add title',
                                              style: TextStyle(
                                                color: Color(0xFF888888),
                                                fontSize: 12,
                                                fontStyle: FontStyle.italic,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                                // Info section
                                Expanded(
                                  flex: 2,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    color: Colors.white,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              t.name,
                                              style: const TextStyle(
                                                fontFamily: 'Segoe UI',
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              t.description,
                                              style: const TextStyle(
                                                fontFamily: 'Segoe UI',
                                                fontSize: 10,
                                                color: Color(0xFF777777),
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF0F0F0),
                                                borderRadius:
                                                    BorderRadius.circular(3),
                                              ),
                                              child: Text(
                                                t.category,
                                                style: const TextStyle(
                                                  fontSize: 9,
                                                  color: Color(0xFF555555),
                                                ),
                                              ),
                                            ),
                                            Text(
                                              'Use template',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.mainButton,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _categoryChips() {
    return _categories.map((cat) {
      final isSel = _selectedCategory == cat;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(cat),
          selected: isSel,
          selectedColor: const Color(0xFFFFEBEE),
          labelStyle: TextStyle(
            fontFamily: 'Segoe UI',
            fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
            color: isSel ? AppColors.mainButton : const Color(0xFF444444),
          ),
          onSelected: (_) => setState(() => _selectedCategory = cat),
        ),
      );
    }).toList();
  }
}
