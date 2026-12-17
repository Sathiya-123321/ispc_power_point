import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ribbon_group_box.dart';
import '../../../core/widgets/ribbon_large_button.dart';
import '../../../state/presentation_controller.dart';

class DesignTab extends ConsumerStatefulWidget {
  const DesignTab({super.key});

  @override
  ConsumerState<DesignTab> createState() => _DesignTabState();
}

class _ThemeDefinition {
  final String id;
  final String name;
  final String font;
  final Color primary;
  final Color secondary;
  final Color background;

  const _ThemeDefinition({
    required this.id,
    required this.name,
    required this.font,
    required this.primary,
    required this.secondary,
    required this.background,
  });
}

class _ColorScheme {
  final String name;
  final Color primary;
  final Color secondary;
  final Color background;

  const _ColorScheme({
    required this.name,
    required this.primary,
    required this.secondary,
    required this.background,
  });
}

class _DesignTabState extends ConsumerState<DesignTab> {
  static const _themes = <_ThemeDefinition>[
    _ThemeDefinition(
      id: '1',
      name: 'Office',
      font: 'Calibri',
      primary: Color(0xFFD24726),
      secondary: Color(0xFF4472C4),
      background: Colors.white,
    ),
    _ThemeDefinition(
      id: '2',
      name: 'Apex',
      font: 'Lucida Sans',
      primary: Color(0xFF6B6565),
      secondary: Color(0xFFCE3A1D),
      background: Color(0xFFF7F7F7),
    ),
    _ThemeDefinition(
      id: '3',
      name: 'Aspect',
      font: 'Verdana',
      primary: Color(0xFFE26B00),
      secondary: Color(0xFF5E8B95),
      background: Color(0xFFFAF8F3),
    ),
    _ThemeDefinition(
      id: '4',
      name: 'Civic',
      font: 'Georgia',
      primary: Color(0xFF7F6000),
      secondary: Color(0xFF385D8A),
      background: Color(0xFFFDFBF4),
    ),
    _ThemeDefinition(
      id: '5',
      name: 'Concourse',
      font: 'Segoe UI',
      primary: Color(0xFF2D5C88),
      secondary: Color(0xFFD9531E),
      background: Color(0xFFF6F9FC),
    ),
    _ThemeDefinition(
      id: '6',
      name: 'Equity',
      font: 'Franklin Gothic',
      primary: Color(0xFFD34925),
      secondary: Color(0xFF6B5848),
      background: Color(0xFFFBF7F4),
    ),
    _ThemeDefinition(
      id: '7',
      name: 'Flow',
      font: 'Calibri',
      primary: Color(0xFF0F6B99),
      secondary: Color(0xFF62A87C),
      background: Color(0xFFF4FAF7),
    ),
    _ThemeDefinition(
      id: '8',
      name: 'Foundry',
      font: 'Palatino Linotype',
      primary: Color(0xFF676767),
      secondary: Color(0xFF3B5E66),
      background: Color(0xFFF7F7F5),
    ),
    _ThemeDefinition(
      id: '9',
      name: 'Median',
      font: 'Tw Cen MT',
      primary: Color(0xFF943734),
      secondary: Color(0xFF52606B),
      background: Color(0xFFF9F6F6),
    ),
    _ThemeDefinition(
      id: '10',
      name: 'Metro',
      font: 'Consolas',
      primary: Color(0xFF4E8542),
      secondary: Color(0xFFC0504D),
      background: Color(0xFFF6FAF5),
    ),
    _ThemeDefinition(
      id: '11',
      name: 'Module',
      font: 'Corbel',
      primary: Color(0xFF5A6376),
      secondary: Color(0xFFC08237),
      background: Color(0xFFF8F8FA),
    ),
    _ThemeDefinition(
      id: '12',
      name: 'Opulent',
      font: 'Trebuchet MS',
      primary: Color(0xFFB13F64),
      secondary: Color(0xFF6B728E),
      background: Color(0xFFFCF7FA),
    ),
  ];

  static const _colorSchemes = <_ColorScheme>[
    _ColorScheme(
      name: 'Office',
      primary: Color(0xFFD24726),
      secondary: Color(0xFF4472C4),
      background: Colors.white,
    ),
    _ColorScheme(
      name: 'Grayscale',
      primary: Color(0xFF404040),
      secondary: Color(0xFF808080),
      background: Color(0xFFFAFAFA),
    ),
    _ColorScheme(
      name: 'Apex',
      primary: Color(0xFFCE3A1D),
      secondary: Color(0xFF6B6565),
      background: Color(0xFFF7F7F7),
    ),
    _ColorScheme(
      name: 'Aspect',
      primary: Color(0xFFE26B00),
      secondary: Color(0xFF5E8B95),
      background: Color(0xFFFAF8F3),
    ),
    _ColorScheme(
      name: 'Civic',
      primary: Color(0xFF7F6000),
      secondary: Color(0xFF385D8A),
      background: Color(0xFFFDFBF4),
    ),
    _ColorScheme(
      name: 'Solstice',
      primary: Color(0xFFBF9000),
      secondary: Color(0xFF3C6E9F),
      background: Color(0xFFFFFDF2),
    ),
    _ColorScheme(
      name: 'Trek',
      primary: Color(0xFF548235),
      secondary: Color(0xFF2E75B6),
      background: Color(0xFFF4FAF2),
    ),
  ];

  static const _fonts = <String>[
    'Calibri',
    'Arial',
    'Times New Roman',
    'Segoe UI',
    'Verdana',
    'Georgia',
    'Trebuchet MS',
  ];

  static const _backgroundPresets = <MapEntry<String, Color>>[
    MapEntry('White', Colors.white),
    MapEntry('Light Gray', Color(0xFFF2F2F2)),
    MapEntry('Soft Blue', Color(0xFFE8F1FA)),
    MapEntry('Warm Cream', Color(0xFFFDF6E3)),
    MapEntry('Mint', Color(0xFFEAF6F0)),
    MapEntry('Dark', Color(0xFF263348)),
  ];

  void _applyTheme(_ThemeDefinition theme) {
    ref
        .read(presentationControllerProvider.notifier)
        .applyTheme(
          name: theme.name,
          primary: theme.primary,
          secondary: theme.secondary,
          font: theme.font,
          background: theme.background,
        );
  }

  void _applyFont(String font) {
    final current = ref.read(presentationControllerProvider);
    ref
        .read(presentationControllerProvider.notifier)
        .applyTheme(
          name: current.themeName,
          primary: current.themePrimary,
          secondary: current.themeSecondary,
          font: font,
          background: current.slideBackground,
        );
  }

  void _applyEffects(bool enabled) {
    ref
        .read(presentationControllerProvider.notifier)
        .applyShadowToAllSlides(enabled);
  }

  void _applyBackground(Color color) {
    ref.read(presentationControllerProvider.notifier).setBackground(color);
  }

  void _showSingleChoiceDialog({
    required String title,
    required List<String> options,
    required String? current,
    required ValueChanged<String> onSelected,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        children: options
            .map(
              (option) => SimpleDialogOption(
                onPressed: () {
                  Navigator.pop(ctx);
                  onSelected(option);
                },
                child: Row(
                  children: [
                    Icon(
                      option == current
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      option,
                      style: const TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  void _showColorsDialog() {
    final current = ref.read(presentationControllerProvider);
    showDialog<void>(
      context: context,
      builder: (ctx) => _ColorsDialog(
        schemes: _colorSchemes,
        initialName: current.themeName,
        initialPrimary: current.themePrimary,
        initialSecondary: current.themeSecondary,
        initialBackground: current.slideBackground,
        onApply: (name, primary, secondary, background) {
          ref
              .read(presentationControllerProvider.notifier)
              .applyTheme(
                name: name,
                primary: primary,
                secondary: secondary,
                background: background,
              );
        },
      ),
    );
  }

  void _showFontsDialog() {
    final current = ref.read(presentationControllerProvider);
    _showSingleChoiceDialog(
      title: 'Theme Fonts',
      options: _fonts,
      current: current.themeFont,
      onSelected: _applyFont,
    );
  }

  void _showEffectsDialog() {
    final current = ref.read(presentationControllerProvider);
    final shadowOn =
        current.slides.isNotEmpty &&
        current.slides.first.elements.isNotEmpty &&
        current.slides.first.elements.first.hasShadow;
    _showSingleChoiceDialog(
      title: 'Theme Effects',
      options: shadowOn
          ? ['Office Effects (Shadows)', 'No Effects']
          : ['No Effects', 'Office Effects (Shadows)'],
      current: shadowOn ? 'Office Effects (Shadows)' : 'No Effects',
      onSelected: (value) => _applyEffects(value.startsWith('Office')),
    );
  }

  void _showBackgroundStylesDialog() {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text(
          'Background Styles',
          style: TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        children: [
          ..._backgroundPresets.map(
            (preset) => SimpleDialogOption(
              onPressed: () {
                Navigator.pop(ctx);
                _applyBackground(preset.value);
              },
              child: Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: preset.value,
                      border: Border.all(color: AppColors.border),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    preset.key,
                    style: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const PopupMenuDivider(),
          SimpleDialogOption(
            onPressed: () {
              Navigator.pop(ctx);
              _showFormatBackgroundDialog();
            },
            child: const Text(
              'Format Background...',
              style: TextStyle(fontFamily: 'Segoe UI', fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  void _showFormatBackgroundDialog() {
    final presentation = ref.read(presentationControllerProvider);
    final hexController = TextEditingController(
      text: '#${presentation.slideBackground.toHexString()}',
    );
    Color selected = presentation.slideBackground;
    String fillType = 'Solid fill';
    double transparency = 0.0;
    Color gradientEnd = const Color(0xFFD9E2F3);
    String selectedPattern = 'Diagonal Stripes';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text(
            'Format Background',
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Fill',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: ['Solid fill', 'Gradient fill', 'Pattern fill']
                        .map((type) {
                          final isSelected = fillType == type;
                          return ChoiceChip(
                            label: Text(
                              type,
                              style: const TextStyle(fontSize: 11),
                            ),
                            selected: isSelected,
                            onSelected: (_) => setState(() => fillType = type),
                          );
                        })
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Color Presets',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _backgroundPresets.map((preset) {
                      final isSelected = preset.value == selected;
                      return InkWell(
                        onTap: () {
                          setState(() => selected = preset.value);
                          hexController.text = '#${preset.value.toHexString()}';
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: preset.value,
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.accent
                                  : AppColors.borderStrong,
                              width: isSelected ? 2 : 1,
                            ),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (fillType == 'Gradient fill') ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Gradient Secondary Color',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children:
                          [
                            const Color(0xFFD9E2F3),
                            const Color(0xFFFCE4D6),
                            const Color(0xFFE2EFDA),
                            const Color(0xFFEDEDED),
                          ].map((c) {
                            final isSel = gradientEnd == c;
                            return InkWell(
                              onTap: () => setState(() => gradientEnd = c),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [selected, c],
                                  ),
                                  border: Border.all(
                                    color: isSel
                                        ? AppColors.accent
                                        : AppColors.borderStrong,
                                    width: isSel ? 2 : 1,
                                  ),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            );
                          }).toList(),
                    ),
                  ],
                  if (fillType == 'Pattern fill') ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Pattern',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedPattern,
                      isDense: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items:
                          const [
                                'Diagonal Stripes',
                                'Horizontal Grid',
                                'Dotted',
                                'Crosshatch',
                              ]
                              .map(
                                (p) =>
                                    DropdownMenuItem(value: p, child: Text(p)),
                              )
                              .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => selectedPattern = v);
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text(
                        'Transparency',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${(transparency * 100).round()}%',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                  Slider(
                    value: transparency,
                    min: 0.0,
                    max: 0.9,
                    onChanged: (v) => setState(() => transparency = v),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: hexController,
                    decoration: const InputDecoration(
                      labelText: 'Custom Hex (e.g. #F5F5F5)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (value) {
                      final parsed = _parseHex(value);
                      if (parsed != null) setState(() => selected = parsed);
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _applyBackground(Colors.white);
              },
              child: const Text('Reset Background'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final base = _parseHex(hexController.text) ?? selected;
                final effective = transparency > 0
                    ? Color.lerp(base, Colors.white, transparency) ?? base
                    : base;
                Navigator.pop(ctx);
                _applyBackground(effective);
              },
              child: const Text('Apply to All'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSlideSetupDialog() {
    final presentation = ref.read(presentationControllerProvider);
    Color selected = presentation.slideBackground;
    bool hideGraphics = presentation.hideBackgroundGraphics;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text(
            'Slide Setup',
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SizedBox(
            width: 330,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Slide background',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _backgroundPresets.map((preset) {
                    final isSelected = preset.value == selected;
                    return InkWell(
                      onTap: () => setState(() => selected = preset.value),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: preset.value,
                          border: Border.all(
                            color: isSelected
                                ? AppColors.accent
                                : AppColors.borderStrong,
                            width: isSelected ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: hideGraphics,
                  onChanged: (value) =>
                      setState(() => hideGraphics = value ?? false),
                  title: const Text(
                    'Hide background graphics',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final notifier = ref.read(
                  presentationControllerProvider.notifier,
                );
                notifier.setBackground(selected);
                notifier.setHideBackgroundGraphics(hideGraphics);
                Navigator.pop(ctx);
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }

  static Color? _parseHex(String value) {
    var hex = value.trim().replaceFirst('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    if (hex.length != 8) return null;
    final parsed = int.tryParse(hex, radix: 16);
    return parsed == null ? null : Color(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final presentation = ref.watch(presentationControllerProvider);
    final matchingThemes = _themes
        .where((theme) => theme.name == presentation.themeName)
        .toList();
    final selectedThemeId = matchingThemes.isEmpty
        ? '1'
        : matchingThemes.first.id;

    const galleryWidth = 470.0;
    const variantWidth = 252.0;
    const customizeWidth = 175.0;
    const gap = 4.0;
    const totalWidth =
        galleryWidth + variantWidth + customizeWidth + gap * 2 + 12;

    return Container(
      height: 128,
      color: AppColors.ribbon,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: totalWidth,
          height: 124,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: galleryWidth,
                child: _buildThemesGroup(selectedThemeId),
              ),
              const SizedBox(width: gap),
              SizedBox(width: variantWidth, child: _buildVariantsGroup()),
              const SizedBox(width: gap),
              SizedBox(width: customizeWidth, child: _buildCustomizeGroup()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCustomizeGroup() {
    return _group(
      title: 'Customize',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _largeButton(
            label: 'Slide\nSize',
            icon: Icons.aspect_ratio_outlined,
            onPressed: _showSlideSetupDialog,
            width: 64,
          ),
          const SizedBox(width: 4),
          _largeButton(
            label: 'Format\nBackground',
            icon: Icons.format_color_fill_outlined,
            onPressed: _showFormatBackgroundDialog,
            width: 78,
          ),
        ],
      ),
    );
  }

  Widget _buildThemesGroup(String selectedThemeId) {
    final visibleThemes = _themes.take(8).toList();
    return _group(
      title: 'Themes',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final theme in visibleThemes)
            _themeTile(theme, theme.id == selectedThemeId),
          const SizedBox(width: 2),
          Tooltip(
            message: 'More Themes',
            child: InkWell(
              onTap: () => _showMoreThemesDialog(selectedThemeId),
              borderRadius: BorderRadius.circular(2),
              child: Container(
                width: 22,
                height: 62,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: const Icon(
                  Icons.keyboard_arrow_down,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMoreThemesDialog(String selectedThemeId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'All Themes',
          style: TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: 420,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _themes
                .map(
                  (t) => InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      _applyTheme(t);
                    },
                    child: _themeTile(t, t.id == selectedThemeId),
                  ),
                )
                .toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _themeTile(_ThemeDefinition theme, bool isSelected) {
    return Tooltip(
      message: '${theme.name} theme',
      child: InkWell(
        onTap: () => _applyTheme(theme),
        child: Container(
          width: 48,
          height: 62,
          margin: const EdgeInsets.only(right: 3),
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.accentTint : Colors.transparent,
            border: Border.all(
              color: isSelected ? AppColors.accent : AppColors.border,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 3,
                child: Container(
                  color: Colors.white,
                  padding: const EdgeInsets.only(left: 3),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Aa',
                    style: TextStyle(
                      fontFamily: theme.font,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: theme.primary,
                    ),
                  ),
                ),
              ),
              Container(height: 8, color: theme.primary),
              Container(height: 5, color: theme.secondary),
              const SizedBox(height: 2),
              Text(
                theme.name,
                style: const TextStyle(fontSize: 8, color: Color(0xFF222222)),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVariantsGroup() {
    return _group(
      title: 'Variants',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _variantPreview(
            label: 'Colors',
            onPressed: _showColorsDialog,
            preview: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFD2D0CE)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: Column(
                  children: [
                    Row(
                      children: [
                        for (final c in [
                          Colors.blue,
                          Colors.red,
                          Colors.orange,
                        ])
                          Expanded(child: Container(height: 8, color: c)),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        for (final c in [
                          Colors.green,
                          Colors.purple,
                          Colors.teal,
                        ])
                          Expanded(child: Container(height: 8, color: c)),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        for (final c in [
                          Colors.pink,
                          Colors.amber,
                          Colors.indigo,
                        ])
                          Expanded(child: Container(height: 8, color: c)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          _variantPreview(
            label: 'Fonts',
            onPressed: _showFontsDialog,
            preview: Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFD2D0CE)),
              ),
              child: const Text(
                'Aa',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF365F91),
                ),
              ),
            ),
          ),
          _variantPreview(
            label: 'Effects',
            onPressed: _showEffectsDialog,
            preview: Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.auto_awesome,
                size: 27,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          _variantPreview(
            label: 'Background',
            onPressed: _showBackgroundStylesDialog,
            preview: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFFFFFF),
                    Color(0xFFDCE6F1),
                    Color(0xFF4472C4),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _variantPreview({
    required String label,
    required VoidCallback onPressed,
    required Widget preview,
  }) {
    return Tooltip(
      message: '$label options',
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(3),
        child: SizedBox(
          width: 58,
          height: 72,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              preview,
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 8),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down, size: 11),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _group({required String title, required Widget child}) {
    return RibbonGroupBox(
      title: title,
      height: 124,
      lightStyle: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: child,
      ),
    );
  }

  Widget _largeButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
    double width = 58,
  }) {
    return RibbonLargeButton(
      label: label,
      icon: icon,
      onPressed: onPressed,
      width: width,
    );
  }
}

extension on Color {
  String toHexString() =>
      (toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();
}

/// Theme Colors picker with a live preview. Nothing is applied to the deck
/// until the user presses Apply.
class _ColorsDialog extends StatefulWidget {
  final List<_ColorScheme> schemes;
  final String initialName;
  final Color initialPrimary;
  final Color initialSecondary;
  final Color initialBackground;
  final void Function(
    String name,
    Color primary,
    Color secondary,
    Color background,
  )
  onApply;

  const _ColorsDialog({
    required this.schemes,
    required this.initialName,
    required this.initialPrimary,
    required this.initialSecondary,
    required this.initialBackground,
    required this.onApply,
  });

  @override
  State<_ColorsDialog> createState() => _ColorsDialogState();
}

class _ColorsDialogState extends State<_ColorsDialog> {
  late Color _primary = widget.initialPrimary;
  late Color _secondary = widget.initialSecondary;
  late Color _background = widget.initialBackground;
  late String _name = widget.initialName;

  bool get _isCustom => !widget.schemes.any(
    (scheme) =>
        scheme.primary == _primary &&
        scheme.secondary == _secondary &&
        scheme.background == _background,
  );

  void _selectScheme(_ColorScheme scheme) {
    setState(() {
      _primary = scheme.primary;
      _secondary = scheme.secondary;
      _background = scheme.background;
      _name = scheme.name;
    });
  }

  Future<void> _pick(Color initial, ValueChanged<Color> onPicked) async {
    final color = await showDialog<Color>(
      context: context,
      builder: (_) => _ColorPickerDialog(initial: initial),
    );
    if (color == null) return;
    setState(() {
      onPicked(color);
      _name = 'Custom';
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.palette_outlined, size: 20),
          SizedBox(width: 8),
          Text(
            'Theme Colors',
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: width < 620 ? width - 48 : 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Built-in schemes',
                style: TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final scheme in widget.schemes) _schemeTile(scheme),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Custom colors',
                style: TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              _colorRow('Primary', _primary, (color) => _primary = color),
              _colorRow('Secondary', _secondary, (color) => _secondary = color),
              _colorRow(
                'Background',
                _background,
                (color) => _background = color,
              ),
              if (_isCustom)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    'Custom theme colors will be saved with the presentation.',
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 10,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              const Text(
                'Preview',
                style: TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              _preview(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            widget.onApply(_name, _primary, _secondary, _background);
            Navigator.pop(context);
          },
          child: const Text('Apply'),
        ),
      ],
    );
  }

  Widget _schemeTile(_ColorScheme scheme) {
    final selected =
        !_isCustom &&
        scheme.primary == _primary &&
        scheme.secondary == _secondary &&
        scheme.background == _background;
    return InkWell(
      onTap: () => _selectScheme(scheme),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 116,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: scheme.background,
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.border,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Container(height: 8, color: scheme.primary)),
                Expanded(child: Container(height: 8, color: scheme.secondary)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    scheme.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 10.5,
                      color: AppColors.text,
                    ),
                  ),
                ),
                if (selected)
                  const Icon(
                    Icons.check_circle,
                    size: 13,
                    color: AppColors.accent,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _colorRow(String label, Color color, ValueChanged<Color> assign) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
            ),
          ),
          InkWell(
            onTap: () => _pick(color, assign),
            borderRadius: BorderRadius.circular(4),
            child: Container(
              width: 40,
              height: 24,
              decoration: BoxDecoration(
                color: color,
                border: Border.all(color: AppColors.borderStrong),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '#${color.toHexString()}',
            style: const TextStyle(
              fontFamily: 'Consolas',
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: () => _pick(color, assign),
            child: const Text('Choose...'),
          ),
        ],
      ),
    );
  }

  Widget _preview() {
    final titleColor = _background.computeLuminance() > 0.55
        ? const Color(0xFF222222)
        : Colors.white;
    return Container(
      height: 170,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _background,
        border: Border.all(color: AppColors.borderStrong),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 12, color: _primary),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 8, color: _secondary),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Presentation title',
                          style: TextStyle(
                            fontFamily: 'Segoe UI',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 6,
                          width: 210,
                          color: _primary.withValues(alpha: 0.75),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: 6,
                          width: 160,
                          color: _secondary.withValues(alpha: 0.65),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: 6,
                          width: 185,
                          color: titleColor.withValues(alpha: 0.22),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(width: 8, color: _secondary),
              ],
            ),
          ),
          Container(height: 18, color: _primary),
        ],
      ),
    );
  }
}

class _ColorPickerDialog extends StatefulWidget {
  final Color initial;

  const _ColorPickerDialog({required this.initial});

  @override
  State<_ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<_ColorPickerDialog> {
  static const _palette = <Color>[
    Color(0xFFFFFFFF),
    Color(0xFFF2F2F2),
    Color(0xFFD9D9D9),
    Color(0xFFA6A6A6),
    Color(0xFF7F7F7F),
    Color(0xFF404040),
    Color(0xFF000000),
    Color(0xFFC00000),
    Color(0xFFE53935),
    Color(0xFFFF7B72),
    Color(0xFFED7D31),
    Color(0xFFFFC000),
    Color(0xFFFFEB3B),
    Color(0xFF9CCC65),
    Color(0xFF4CAF50),
    Color(0xFF2E7D32),
    Color(0xFF00BFA5),
    Color(0xFF26C6DA),
    Color(0xFF29ABE2),
    Color(0xFF2E75B6),
    Color(0xFF1F3F73),
    Color(0xFF5B2C6F),
    Color(0xFF8E44AD),
    Color(0xFFCE3A6D),
  ];

  late Color _current = widget.initial;
  late final TextEditingController _hex = TextEditingController(
    text: widget.initial.toHexString(),
  );

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _applyHex(String value) {
    final cleaned = value.replaceAll('#', '').trim();
    final parsed = int.tryParse(cleaned, radix: 16);
    if (parsed == null) return;
    final color = cleaned.length <= 6
        ? Color(0xFF000000 | parsed)
        : Color(parsed);
    setState(() => _current = color);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Pick a color',
        style: TextStyle(
          fontFamily: 'Segoe UI',
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 48,
              decoration: BoxDecoration(
                color: _current,
                border: Border.all(color: AppColors.borderStrong),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _hex,
              decoration: const InputDecoration(
                labelText: 'Hex color',
                hintText: 'RRGGBB',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: _applyHex,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final color in _palette)
                  InkWell(
                    onTap: () {
                      setState(() {
                        _current = color;
                        _hex.text = color.toHexString();
                      });
                    },
                    child: Container(
                      width: 30,
                      height: 24,
                      decoration: BoxDecoration(
                        color: color,
                        border: Border.all(
                          color: color == _current
                              ? AppColors.accent
                              : AppColors.borderStrong,
                          width: color == _current ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _current),
          child: const Text('Use Color'),
        ),
      ],
    );
  }
}
