import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/responsive/app_layout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/presentation.dart';
import '../../../data/models/slide.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';
import 'slide_preview.dart';

/// Slide / Handout / Notes master editing surface used by the View ribbon.
///
/// PowerPoint keeps the ribbon visible while a master is open, so this widget
/// lives inside the editor body instead of a separate route. Theme colours,
/// fonts and background changes are applied to the real presentation; handout
/// and notes options drive the live master preview.
class MasterView extends ConsumerStatefulWidget {
  const MasterView({super.key});

  @override
  ConsumerState<MasterView> createState() => _MasterViewState();
}

class _MasterViewState extends ConsumerState<MasterView> {
  int _selectedLayout = 0;
  int _slidesPerPage = 6;
  double _notesFontSize = 14;
  String _header = '';
  String _footer = '';
  bool _showPageNumber = true;

  static const List<SlideLayoutType> _layouts = [
    SlideLayoutType.titleSlide,
    SlideLayoutType.titleAndContent,
    SlideLayoutType.blank,
  ];

  static const List<Color> _colorChoices = [
    Color(0xFFD24726),
    Color(0xFF4472C4),
    Color(0xFF2E7D52),
    Color(0xFF7030A0),
    Color(0xFF00838F),
    Color(0xFFFF8F00),
    Color(0xFF37474F),
    Color(0xFFB71C1C),
  ];

  static const List<Color> _backgroundChoices = [
    Colors.white,
    Color(0xFFF5F7FA),
    Color(0xFFEAF2FB),
    Color(0xFFFFF8E1),
    Color(0xFFE8F5E9),
    Color(0xFF212121),
  ];

  static const List<String> _fonts = [
    'Calibri',
    'Segoe UI',
    'Arial',
    'Times New Roman',
    'Georgia',
    'Verdana',
    'Consolas',
  ];

  @override
  Widget build(BuildContext context) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final mode = editorState.viewMode;
    final mobile = useMobileLayout(context);
    final title = switch (mode) {
      EditorViewMode.handoutMaster => 'Handout Master',
      EditorViewMode.notesMaster => 'Notes Master',
      _ => 'Slide Master',
    };

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.workspaceGradientStart,
            AppColors.workspaceGradientEnd,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Icon(_modeIcon(mode), size: 15, color: AppColors.textSecondary),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                ),
                if (!mobile) ...[
                  const SizedBox(width: 12),
                  const Flexible(
                    child: Text(
                      'Editing the master \u2014 changes apply to every slide',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                if (!mobile) ...[
                  Text(
                    presentation.themeName,
                    style: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                if (mobile)
                  IconButton(
                    tooltip: 'Close Master View',
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 36,
                      height: 32,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: () => ref
                        .read(editorControllerProvider.notifier)
                        .setViewMode(EditorViewMode.normal),
                    icon: const Icon(Icons.close, size: 18),
                  )
                else
                  TextButton.icon(
                    onPressed: () => ref
                        .read(editorControllerProvider.notifier)
                        .setViewMode(EditorViewMode.normal),
                    icon: const Icon(Icons.close, size: 14),
                    label: const Text(
                      'Close Master View',
                      style: TextStyle(fontSize: 11),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 24),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: mobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _preview(presentation, mode)),
                      _buildMobileStrip(mode),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _leftPanel(mode),
                      Expanded(child: _preview(presentation, mode)),
                      _propertiesPanel(presentation, mode),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  IconData _modeIcon(EditorViewMode mode) {
    return switch (mode) {
      EditorViewMode.handoutMaster => Icons.print_outlined,
      EditorViewMode.notesMaster => Icons.edit_note_outlined,
      _ => Icons.auto_awesome_motion_outlined,
    };
  }

  // ── Left panel ─────────────────────────────────────────────────────────────

  Widget _leftPanel(EditorViewMode mode) {
    return Container(
      width: 190,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Text(
              mode == EditorViewMode.slideMaster ? 'Layouts' : 'Master Pages',
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: mode == EditorViewMode.slideMaster
                ? _layoutList()
                : _pageList(mode),
          ),
        ],
      ),
    );
  }

  Widget _layoutList() {
    const labels = ['Title Slide', 'Title and Content', 'Blank'];
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: labels.length,
      itemBuilder: (context, index) {
        final selected = _selectedLayout == index;
        return GestureDetector(
          onTap: () => setState(() => _selectedLayout = index),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: selected ? AppColors.accentTint : AppColors.surface,
              border: Border.all(
                color: selected ? AppColors.accent : AppColors.border,
                width: selected ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Container(
                    color: const Color(0xFFF7FAFE),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: _layoutSample(index),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  labels[index],
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 10,
                    color: Color(0xFF333333),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _layoutSample(int index) {
    final presentation = ref.watch(presentationControllerProvider);
    final slide = Slide.createDefault(index: 1, layout: _layouts[index]);
    return SlidePreview(presentation: presentation, slide: slide);
  }

  Widget _pageList(EditorViewMode mode) {
    final items = mode == EditorViewMode.handoutMaster
        ? const ['Handout Page', 'Header & Footer']
        : const ['Notes Page', 'Header & Footer'];
    return ListView(
      padding: const EdgeInsets.all(8),
      children: [
        for (final item in items)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFC9D6E5)),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.description_outlined,
                  size: 15,
                  color: Color(0xFF4472C4),
                ),
                const SizedBox(width: 8),
                Text(
                  item,
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 11,
                    color: Color(0xFF333333),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ── Preview ────────────────────────────────────────────────────────────────

  Widget _preview(Presentation presentation, EditorViewMode mode) {
    if (mode == EditorViewMode.handoutMaster) {
      return _handoutPreview(presentation);
    }
    if (mode == EditorViewMode.notesMaster) {
      return _notesPreview(presentation);
    }
    return _slideMasterPreview(presentation);
  }

  Widget _buildMobileStrip(EditorViewMode mode) {
    const labels = ['Title Slide', 'Title and Content', 'Blank'];
    return Container(
      height: 50,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                if (mode == EditorViewMode.slideMaster)
                  for (var i = 0; i < labels.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(
                          labels[i],
                          style: const TextStyle(fontSize: 11),
                        ),
                        selected: _selectedLayout == i,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => _selectedLayout = i),
                      ),
                    )
                else
                  ActionChip(
                    avatar: Icon(
                      mode == EditorViewMode.handoutMaster
                          ? Icons.print_outlined
                          : Icons.edit_note_outlined,
                      size: 15,
                    ),
                    label: Text(
                      mode == EditorViewMode.handoutMaster
                          ? 'Handout pages'
                          : 'Notes pages',
                      style: const TextStyle(fontSize: 11),
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openPagesSheet(mode),
                  ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => _openPropertiesSheet(mode),
            icon: const Icon(Icons.tune, size: 16),
            label: const Text('Properties', style: TextStyle(fontSize: 11)),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  Future<void> _openPagesSheet(EditorViewMode mode) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SizedBox(
        height: mobileSheetHeight(sheetContext, fraction: 0.55),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    size: 18,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      mode == EditorViewMode.handoutMaster
                          ? 'Handout Master Pages'
                          : 'Notes Master Pages',
                      style: const TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
            ),
            Expanded(child: _pageList(mode)),
          ],
        ),
      ),
    );
  }

  Future<void> _openPropertiesSheet(EditorViewMode mode) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => Consumer(
        builder: (consumerContext, sheetRef, _) {
          final latest = sheetRef.watch(presentationControllerProvider);
          return StatefulBuilder(
            builder: (context, setSheetState) => SizedBox(
              height: mobileSheetHeight(sheetContext, fraction: 0.82),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: AppColors.border),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.tune,
                          size: 18,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            mode == EditorViewMode.handoutMaster
                                ? 'Handout Master Properties'
                                : mode == EditorViewMode.notesMaster
                                ? 'Notes Master Properties'
                                : 'Slide Master Properties',
                            style: const TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(sheetContext).pop(),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: mode == EditorViewMode.handoutMaster
                          ? _handoutProperties(
                              onChanged: () => setSheetState(() {}),
                            )
                          : mode == EditorViewMode.notesMaster
                          ? _notesProperties(
                              onChanged: () => setSheetState(() {}),
                            )
                          : _slideMasterProperties(
                              latest,
                              onChanged: () => setSheetState(() {}),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _slideMasterPreview(Presentation presentation) {
    final slide = Slide.createDefault(
      index: 1,
      layout: _layouts[_selectedLayout],
    );
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: FittedBox(
          fit: BoxFit.contain,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppColors.selectedOrange, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: SlidePreview(presentation: presentation, slide: slide),
          ),
        ),
      ),
    );
  }

  Widget _handoutPreview(Presentation presentation) {
    final columns = _slidesPerPage == 1
        ? 1
        : (_slidesPerPage == 2 || _slidesPerPage == 4 ? 2 : 3);
    final slides = presentation.slides;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: AspectRatio(
          aspectRatio: 0.75,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFC9D6E5)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_header.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      _header,
                      style: const TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 11,
                        color: Color(0xFF555555),
                      ),
                    ),
                  ),
                Expanded(
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.34,
                    ),
                    itemCount: _slidesPerPage,
                    itemBuilder: (context, index) {
                      if (index >= slides.length) {
                        return Container(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 20,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        );
                      }
                      return Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                        ),
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: SlidePreview(
                            presentation: presentation,
                            slide: slides[index],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (_footer.isNotEmpty || _showPageNumber)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _footer,
                            style: const TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 10,
                              color: Color(0xFF555555),
                            ),
                          ),
                        ),
                        if (_showPageNumber)
                          const Text(
                            '1',
                            style: TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 10,
                              color: Color(0xFF555555),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _notesPreview(Presentation presentation) {
    final slides = presentation.slides;
    final slide = slides.isEmpty ? Slide.createDefault(index: 1) : slides.first;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: AspectRatio(
          aspectRatio: 0.72,
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFC9D6E5)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_header.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _header,
                      style: const TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 10,
                        color: Color(0xFF555555),
                      ),
                    ),
                  ),
                Expanded(
                  flex: 5,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: SlidePreview(
                        presentation: presentation,
                        slide: slide,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 8),
                Expanded(
                  flex: 4,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFD5E1EF)),
                    ),
                    child: Text(
                      slide.notes.trim().isEmpty
                          ? 'Speaker notes appear here at '
                                '${_notesFontSize.toInt()}pt.'
                          : slide.notes,
                      style: TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: _notesFontSize,
                        height: 1.3,
                        color: const Color(0xFF333333),
                      ),
                    ),
                  ),
                ),
                if (_footer.isNotEmpty || _showPageNumber)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _footer,
                            style: const TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 10,
                              color: Color(0xFF555555),
                            ),
                          ),
                        ),
                        if (_showPageNumber)
                          const Text(
                            '1',
                            style: TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 10,
                              color: Color(0xFF555555),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Properties panel ───────────────────────────────────────────────────────

  Widget _propertiesPanel(Presentation presentation, EditorViewMode mode) {
    return Container(
      width: 240,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(left: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: const Text(
              'Master Properties',
              style: TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: mode == EditorViewMode.handoutMaster
                  ? _handoutProperties()
                  : mode == EditorViewMode.notesMaster
                  ? _notesProperties()
                  : _slideMasterProperties(presentation),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Segoe UI',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _swatchRow(
    List<Color> colors,
    Color selected,
    ValueChanged<Color> onSelected,
  ) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final color in colors)
          GestureDetector(
            onTap: () => onSelected(color),
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: color,
                border: Border.all(
                  color: color == selected
                      ? AppColors.accent
                      : AppColors.borderStrong,
                  width: color == selected ? 2 : 1,
                ),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
      ],
    );
  }

  Widget _slideMasterProperties(
    Presentation presentation, {
    VoidCallback? onChanged,
  }) {
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('Theme Colors'),
        _swatchRow(_colorChoices, presentation.themePrimary, (color) {
          presNotifier.applyTheme(primary: color);
        }),
        const SizedBox(height: 10),
        _sectionLabel('Accent Color'),
        _swatchRow(_colorChoices, presentation.themeSecondary, (color) {
          presNotifier.applyTheme(secondary: color);
        }),
        const SizedBox(height: 10),
        _sectionLabel('Background'),
        _swatchRow(_backgroundChoices, presentation.slideBackground, (color) {
          presNotifier.setBackground(color);
        }),
        const SizedBox(height: 10),
        _sectionLabel('Theme Font'),
        DropdownButtonFormField<String>(
          initialValue: _fonts.contains(presentation.themeFont)
              ? presentation.themeFont
              : 'Calibri',
          isExpanded: true,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            isDense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
          items: [
            for (final font in _fonts)
              DropdownMenuItem(
                value: font,
                child: Text(
                  font,
                  style: TextStyle(fontFamily: font, fontSize: 12),
                ),
              ),
          ],
          onChanged: (font) {
            if (font != null) presNotifier.applyTheme(font: font);
          },
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Hide background graphics',
            style: TextStyle(fontFamily: 'Segoe UI', fontSize: 11),
          ),
          value: presentation.hideBackgroundGraphics,
          activeThumbColor: AppColors.mainButton,
          onChanged: (value) {
            presNotifier.setHideBackgroundGraphics(value);
            onChanged?.call();
          },
        ),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: () {
            presNotifier.applyTheme(
              primary: presentation.themePrimary,
              secondary: presentation.themeSecondary,
              font: presentation.themeFont,
              background: presentation.slideBackground,
            );
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Theme applied to all slide layouts.'),
                duration: Duration(seconds: 1),
              ),
            );
          },
          icon: const Icon(Icons.done_all, size: 15),
          label: const Text(
            'Apply to All Layouts',
            style: TextStyle(fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _handoutProperties({VoidCallback? onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('Slides per page'),
        DropdownButtonFormField<int>(
          initialValue: _slidesPerPage,
          isExpanded: true,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            isDense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
          items: const [
            DropdownMenuItem(value: 1, child: Text('1 slide')),
            DropdownMenuItem(value: 2, child: Text('2 slides')),
            DropdownMenuItem(value: 3, child: Text('3 slides')),
            DropdownMenuItem(value: 4, child: Text('4 slides')),
            DropdownMenuItem(value: 6, child: Text('6 slides')),
            DropdownMenuItem(value: 9, child: Text('9 slides')),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() => _slidesPerPage = value);
            onChanged?.call();
          },
        ),
        const SizedBox(height: 12),
        _sectionLabel('Header'),
        _textField(
          initialValue: _header,
          hint: 'Handout header',
          onChanged: (value) => setState(() => _header = value),
        ),
        const SizedBox(height: 10),
        _sectionLabel('Footer'),
        _textField(
          initialValue: _footer,
          hint: 'Handout footer',
          onChanged: (value) => setState(() => _footer = value),
        ),
        const SizedBox(height: 6),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Show page number',
            style: TextStyle(fontFamily: 'Segoe UI', fontSize: 11),
          ),
          value: _showPageNumber,
          activeThumbColor: AppColors.mainButton,
          onChanged: (value) {
            setState(() => _showPageNumber = value);
            onChanged?.call();
          },
        ),
      ],
    );
  }

  Widget _notesProperties({VoidCallback? onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('Notes text size'),
        Row(
          children: [
            Expanded(
              child: Slider(
                min: 10,
                max: 24,
                divisions: 14,
                value: _notesFontSize,
                label: '${_notesFontSize.toInt()} pt',
                activeColor: AppColors.mainButton,
                onChanged: (value) {
                  setState(() => _notesFontSize = value);
                  onChanged?.call();
                },
              ),
            ),
            SizedBox(
              width: 38,
              child: Text(
                '${_notesFontSize.toInt()}',
                style: const TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 11,
                  color: Color(0xFF333333),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _sectionLabel('Header'),
        _textField(
          initialValue: _header,
          hint: 'Notes header',
          onChanged: (value) => setState(() => _header = value),
        ),
        const SizedBox(height: 10),
        _sectionLabel('Footer'),
        _textField(
          initialValue: _footer,
          hint: 'Notes footer',
          onChanged: (value) => setState(() => _footer = value),
        ),
        const SizedBox(height: 6),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Show page number',
            style: TextStyle(fontFamily: 'Segoe UI', fontSize: 11),
          ),
          value: _showPageNumber,
          activeThumbColor: AppColors.mainButton,
          onChanged: (value) {
            setState(() => _showPageNumber = value);
            onChanged?.call();
          },
        ),
        const SizedBox(height: 8),
        const Text(
          'Notes master changes affect the Notes Page and printed notes.',
          style: TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 10,
            color: Color(0xFF6B7280),
          ),
        ),
      ],
    );
  }

  Widget _textField({
    required String initialValue,
    required String hint,
    required ValueChanged<String> onChanged,
  }) {
    return TextFormField(
      initialValue: initialValue,
      style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
      decoration: InputDecoration(
        hintText: hint,
        border: const OutlineInputBorder(),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      onChanged: onChanged,
    );
  }
}
