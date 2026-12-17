import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/app_layout.dart';
import '../../core/theme/app_colors.dart';
import '../../state/presentation_controller.dart';

class NewPresentationScreen extends ConsumerStatefulWidget {
  const NewPresentationScreen({super.key});

  @override
  ConsumerState<NewPresentationScreen> createState() =>
      _NewPresentationScreenState();
}

class _NewPresentationScreenState extends ConsumerState<NewPresentationScreen> {
  final _nameController = TextEditingController(text: 'Presentation1');
  String _selectedSize = '4:3 Standard (10" × 7.5")';
  String _selectedTheme = 'Default';
  int _hoveredTheme = -1;

  final List<String> _sizes = [
    '4:3 Standard (10" × 7.5")',
    '16:9 Widescreen (13.33" × 7.5")',
    '16:10 (10" × 6.25")',
    'A4 Paper (10" × 7.08")',
    'Custom...',
  ];

  final List<Map<String, dynamic>> _themes = [
    {
      'name': 'Default',
      'bg': const Color(0xFFFFFFFF),
      'accent': const Color(0xFF4472C4),
    },
    {
      'name': 'Celestial',
      'bg': const Color(0xFF1B2B4B),
      'accent': const Color(0xFF5B9BD5),
    },
    {
      'name': 'Coral Sunset',
      'bg': const Color(0xFFFFF5F0),
      'accent': const Color(0xFFD24726),
    },
    {
      'name': 'Forest',
      'bg': const Color(0xFFF0FAF4),
      'accent': const Color(0xFF2E7D52),
    },
    {
      'name': 'Slate',
      'bg': const Color(0xFFF5F5F5),
      'accent': const Color(0xFF4A4A4A),
    },
    {
      'name': 'Royal Blue',
      'bg': const Color(0xFFEEF4FF),
      'accent': const Color(0xFF2355B1),
    },
    {
      'name': 'Amber',
      'bg': const Color(0xFFFFFBF0),
      'accent': const Color(0xFFD97706),
    },
    {
      'name': 'Rose',
      'bg': const Color(0xFFFFF0F3),
      'accent': const Color(0xFFBE185D),
    },
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = useMobileLayout(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF3F3F3),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 8 : 0),
            child: Container(
              width: isMobile ? double.infinity : 720,
              constraints: BoxConstraints(
                maxHeight: isMobile ? MediaQuery.sizeOf(context).height : 620,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(isMobile ? 12 : 8),
                border: Border.all(color: const Color(0xFFE5E5E5)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1A000000),
                    blurRadius: 28,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 16 : 28,
                      vertical: isMobile ? 12 : 18,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F8F8),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(isMobile ? 12 : 8),
                      ),
                      border: const Border(
                        bottom: BorderSide(color: Color(0xFFE5E5E5)),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.mainButton,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Center(
                            child: Text(
                              'P',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                fontFamily: 'Segoe UI',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'New Presentation',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Cancel',
                          onPressed: () => context.go('/home'),
                          icon: const Icon(
                            Icons.close,
                            size: 20,
                            color: Color(0xFF666666),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Body
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(isMobile ? 18 : 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Presentation Name
                          _sectionLabel('Presentation Name'),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _nameController,
                            style: const TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 13,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Enter presentation name',
                              hintStyle: const TextStyle(
                                color: Color(0xFFAAAAAA),
                                fontFamily: 'Segoe UI',
                                fontSize: 13,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(4),
                                borderSide: const BorderSide(
                                  color: Color(0xFFCCCCCC),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(4),
                                borderSide: BorderSide(
                                  color: AppColors.mainButton,
                                  width: 1.5,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(4),
                                borderSide: const BorderSide(
                                  color: Color(0xFFCCCCCC),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 22),

                          // Slide Size
                          _sectionLabel('Slide Size'),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedSize,
                            style: const TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 13,
                              color: Color(0xFF1A1A1A),
                            ),
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(4),
                                borderSide: const BorderSide(
                                  color: Color(0xFFCCCCCC),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(4),
                                borderSide: const BorderSide(
                                  color: Color(0xFFCCCCCC),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(4),
                                borderSide: BorderSide(
                                  color: AppColors.mainButton,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            items: _sizes
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _selectedSize = v!),
                          ),

                          const SizedBox(height: 22),

                          // Theme
                          _sectionLabel('Theme'),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 90,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: _themes.length,
                              itemBuilder: (context, i) {
                                final theme = _themes[i];
                                final isSelected =
                                    _selectedTheme == theme['name'];
                                return MouseRegion(
                                  cursor: SystemMouseCursors.click,
                                  onEnter: (_) =>
                                      setState(() => _hoveredTheme = i),
                                  onExit: (_) =>
                                      setState(() => _hoveredTheme = -1),
                                  child: GestureDetector(
                                    onTap: () => setState(
                                      () => _selectedTheme =
                                          theme['name'] as String,
                                    ),
                                    child: Container(
                                      width: 90,
                                      margin: const EdgeInsets.only(right: 10),
                                      decoration: BoxDecoration(
                                        color: theme['bg'] as Color,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.mainButton
                                              : (_hoveredTheme == i
                                                    ? const Color(0xFFAAAAAA)
                                                    : const Color(0xFFE0E0E0)),
                                          width: isSelected ? 2.5 : 1,
                                        ),
                                        boxShadow: isSelected
                                            ? [
                                                BoxShadow(
                                                  color: AppColors.mainButton
                                                      .withAlpha(77),
                                                  blurRadius: 6,
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            width: 36,
                                            height: 24,
                                            decoration: BoxDecoration(
                                              color: theme['accent'] as Color,
                                              borderRadius:
                                                  BorderRadius.circular(3),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            theme['name'] as String,
                                            style: TextStyle(
                                              fontFamily: 'Segoe UI',
                                              fontSize: 10,
                                              color:
                                                  (theme['bg'] as Color)
                                                          .computeLuminance() <
                                                      0.3
                                                  ? Colors.white
                                                  : const Color(0xFF333333),
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Footer buttons
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 16 : 28,
                      vertical: isMobile ? 12 : 16,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: Color(0xFFEEEEEE))),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        _buildButton(
                          'Cancel',
                          false,
                          () => context.go('/home'),
                        ),
                        _buildButton(
                          'Browse Templates',
                          false,
                          () => context.go('/template-gallery'),
                        ),
                        _buildButton(
                          'Create Presentation',
                          true,
                          _createPresentation,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _createPresentation() {
    final name = _nameController.text.trim();
    final selected = _themes.firstWhere(
      (theme) => theme['name'] == _selectedTheme,
      orElse: () => _themes.first,
    );
    ref
        .read(presentationControllerProvider.notifier)
        .createDeckFromTemplate(
          title: name.isEmpty ? 'Presentation1' : name,
          category: _selectedTheme,
          backgroundColor: selected['bg'] as Color,
          accentColor: selected['accent'] as Color,
          fontFamily: 'Segoe UI',
        );
    context.go('/editor');
  }

  Widget _sectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontFamily: 'Segoe UI',
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Color(0xFF444444),
      ),
    );
  }

  Widget _buildButton(String label, bool isPrimary, VoidCallback onTap) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(
            color: isPrimary ? AppColors.mainButton : Colors.white,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: isPrimary ? AppColors.mainButton : const Color(0xFFCCCCCC),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 13,
              fontWeight: isPrimary ? FontWeight.w600 : FontWeight.normal,
              color: isPrimary ? Colors.white : const Color(0xFF333333),
            ),
          ),
        ),
      ),
    );
  }
}
