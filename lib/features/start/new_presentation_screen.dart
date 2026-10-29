import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';

class NewPresentationScreen extends StatefulWidget {
  const NewPresentationScreen({super.key});

  @override
  State<NewPresentationScreen> createState() => _NewPresentationScreenState();
}

class _NewPresentationScreenState extends State<NewPresentationScreen> {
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
    {'name': 'Default', 'bg': const Color(0xFFFFFFFF), 'accent': const Color(0xFF4472C4)},
    {'name': 'Celestial', 'bg': const Color(0xFF1B2B4B), 'accent': const Color(0xFF5B9BD5)},
    {'name': 'Coral Sunset', 'bg': const Color(0xFFFFF5F0), 'accent': const Color(0xFFD24726)},
    {'name': 'Forest', 'bg': const Color(0xFFF0FAF4), 'accent': const Color(0xFF2E7D52)},
    {'name': 'Slate', 'bg': const Color(0xFFF5F5F5), 'accent': const Color(0xFF4A4A4A)},
    {'name': 'Royal Blue', 'bg': const Color(0xFFEEF4FF), 'accent': const Color(0xFF2355B1)},
    {'name': 'Amber', 'bg': const Color(0xFFFFFBF0), 'accent': const Color(0xFFD97706)},
    {'name': 'Rose', 'bg': const Color(0xFFFFF0F3), 'accent': const Color(0xFFBE185D)},
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F3F3),
      body: Center(
        child: Container(
          width: 720,
          constraints: const BoxConstraints(maxHeight: 620),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE5E5E5)),
            boxShadow: const [
              BoxShadow(color: Color(0x1A000000), blurRadius: 28, offset: Offset(0, 10)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8F8F8),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                  border: Border(bottom: BorderSide(color: Color(0xFFE5E5E5))),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.mainButton,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Center(child: Text('P', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18, fontFamily: 'Segoe UI'))),
                    ),
                    const SizedBox(width: 12),
                    const Text('New Presentation',
                        style: TextStyle(fontFamily: 'Segoe UI', fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
                    const Spacer(),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => context.go('/home'),
                        child: const Icon(Icons.close, size: 18, color: Color(0xFF666666)),
                      ),
                    ),
                  ],
                ),
              ),

              // Body
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Presentation Name
                      _sectionLabel('Presentation Name'),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _nameController,
                        style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Enter presentation name',
                          hintStyle: const TextStyle(color: Color(0xFFAAAAAA), fontFamily: 'Segoe UI', fontSize: 13),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: const BorderSide(color: Color(0xFFCCCCCC)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: BorderSide(color: AppColors.mainButton, width: 1.5),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: const BorderSide(color: Color(0xFFCCCCCC)),
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      // Slide Size
                      _sectionLabel('Slide Size'),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedSize,
                        style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 13, color: Color(0xFF1A1A1A)),
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: const BorderSide(color: Color(0xFFCCCCCC)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: const BorderSide(color: Color(0xFFCCCCCC)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: BorderSide(color: AppColors.mainButton, width: 1.5),
                          ),
                        ),
                        items: _sizes.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                        onChanged: (v) => setState(() => _selectedSize = v!),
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
                            final isSelected = _selectedTheme == theme['name'];
                            return MouseRegion(
                              cursor: SystemMouseCursors.click,
                              onEnter: (_) => setState(() => _hoveredTheme = i),
                              onExit: (_) => setState(() => _hoveredTheme = -1),
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedTheme = theme['name'] as String),
                                child: Container(
                                  width: 90,
                                  margin: const EdgeInsets.only(right: 10),
                                  decoration: BoxDecoration(
                                    color: theme['bg'] as Color,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.mainButton
                                          : (_hoveredTheme == i ? const Color(0xFFAAAAAA) : const Color(0xFFE0E0E0)),
                                      width: isSelected ? 2.5 : 1,
                                    ),
                                    boxShadow: isSelected
                                        ? [BoxShadow(color: AppColors.mainButton.withAlpha(77), blurRadius: 6)]
                                        : null,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 36, height: 24,
                                        decoration: BoxDecoration(
                                          color: theme['accent'] as Color,
                                          borderRadius: BorderRadius.circular(3),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        theme['name'] as String,
                                        style: TextStyle(
                                          fontFamily: 'Segoe UI',
                                          fontSize: 10,
                                          color: (theme['bg'] as Color).computeLuminance() < 0.3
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
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0xFFEEEEEE))),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _buildButton('Cancel', false, () => context.go('/home')),
                    const SizedBox(width: 12),
                    _buildButton('Browse Templates', false, () => context.go('/template-gallery')),
                    const SizedBox(width: 12),
                    _buildButton('Create Presentation', true, () {
                      // TODO: Create presentation in Riverpod state with name/size/theme
                      context.go('/editor');
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Text(label,
        style: const TextStyle(
            fontFamily: 'Segoe UI', fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF444444)));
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
