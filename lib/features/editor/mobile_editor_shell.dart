import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/responsive/app_layout.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/presentation.dart';
import '../../data/models/slide_element.dart';
import '../../services/document_service.dart';
import '../../state/editor_controller.dart';
import '../../state/presentation_controller.dart';
import '../../state/ribbon_controller.dart';
import 'canvas/slide_canvas.dart';
import 'canvas/slide_preview.dart';
import 'dialogs/table_editor_sheet.dart';
import 'file_page.dart';
import 'mobile_slide_panel.dart';
import 'panes/animation_pane.dart';
import 'panes/comments_pane.dart';
import 'panes/format_text_pane.dart';
import 'panes/selection_pane.dart';
import 'panes/thesaurus_pane.dart';
import 'ribbon_host.dart';
import 'views/master_view.dart';
import 'views/notes_page_view.dart';
import 'views/reading_view.dart';
import 'views/slide_sorter_view.dart';

const _standardTabs = <String>[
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

enum _MobilePane { comments, formatText, selection, animation, thesaurus }

/// Touch-first editor shell used on Android/iOS. The desktop composition in
/// [EditorScreen] is left untouched; every mobile surface below drives the
/// same Riverpod state and document services as the desktop UI.
class MobileEditorShell extends ConsumerStatefulWidget {
  const MobileEditorShell({super.key});

  @override
  ConsumerState<MobileEditorShell> createState() => _MobileEditorShellState();
}

class _MobileEditorShellState extends ConsumerState<MobileEditorShell> {
  bool _slidesExpanded = true;
  bool _paneSheetVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ribbon = ref.read(ribbonControllerProvider);
      // The desktop app historically starts in Backstage. On a phone the
      // editor should open on the canvas instead.
      if (ribbon.activeTab == 'File') {
        ref.read(ribbonControllerProvider.notifier).setTab('Home');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final ribbonState = ref.watch(ribbonControllerProvider);

    ref.listen<EditorState>(editorControllerProvider, (previous, next) {
      if (previous == null || _paneSheetVisible) return;
      final selectionChanged =
          previous.selectedElementId != next.selectedElementId;
      final editorNotifier = ref.read(editorControllerProvider.notifier);

      // Selecting an object auto-opens the Format Text pane in the shared
      // controller. On touch screens that would cover the canvas after every
      // tap, so close the flag immediately and expose the pane through the
      // Panels button / ribbon command instead.
      if (selectionChanged && next.isFormatTextPaneOpen) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) editorNotifier.toggleFormatTextPane(false);
        });
      }

      _MobilePane? opened;
      if (!previous.isCommentsPaneOpen && next.isCommentsPaneOpen) {
        opened = _MobilePane.comments;
      } else if (!previous.isFormatTextPaneOpen &&
          next.isFormatTextPaneOpen &&
          !selectionChanged) {
        opened = _MobilePane.formatText;
      } else if (!previous.isSelectionPaneOpen && next.isSelectionPaneOpen) {
        opened = _MobilePane.selection;
      } else if (!previous.isAnimationPaneOpen && next.isAnimationPaneOpen) {
        opened = _MobilePane.animation;
      } else if (!previous.isThesaurusPaneOpen && next.isThesaurusPaneOpen) {
        opened = _MobilePane.thesaurus;
      }
      if (opened != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openPaneSheet(opened!);
        });
      }
    });

    if (ribbonState.activeTab == 'File') {
      return Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(child: const FilePage()),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/home');
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _MobileEditorHeader(presentation: presentation),
              _MobileTabStrip(
                activeTab: ribbonState.activeTab,
                contextualTab: ribbonState.contextualTab,
                onTabSelected: (tab) {
                  ref.read(ribbonControllerProvider.notifier).setTab(tab);
                  if (tab != 'File') {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _openCommandSheet();
                    });
                  }
                },
              ),
              Expanded(child: _buildWorkspace(editorState, presentation)),
              if (MediaQuery.viewInsetsOf(context).bottom == 0) ...[
                if (_selectedElement(presentation, editorState) != null)
                  _buildSelectionBar(presentation, editorState),
                _buildBottomBar(editorState, presentation),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWorkspace(EditorState editorState, Presentation presentation) {
    switch (editorState.viewMode) {
      case EditorViewMode.reading:
        return const ReadingView();
      case EditorViewMode.slideMaster:
      case EditorViewMode.handoutMaster:
      case EditorViewMode.notesMaster:
        return const MasterView();
      case EditorViewMode.slideSorter:
        return const SlideSorterView();
      case EditorViewMode.notesPage:
        return const NotesPageView();
      case EditorViewMode.normal:
      case EditorViewMode.outline:
        final width = MediaQuery.sizeOf(context).width;
        final tablet = width >= 720;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MobileSlidePanel(
              expanded: _slidesExpanded,
              expandedWidth: tablet ? 176 : 112,
              onToggle: () =>
                  setState(() => _slidesExpanded = !_slidesExpanded),
              onOpenGrid: _openSlideGrid,
              onSlideMenu: _openSlideMenu,
            ),
            const Expanded(child: SlideCanvas()),
          ],
        );
    }
  }

  SlideElement? _selectedElement(
    Presentation presentation,
    EditorState editorState,
  ) {
    final id = editorState.selectedElementId;
    if (id == null ||
        editorState.currentSlideIndex < 0 ||
        editorState.currentSlideIndex >= presentation.slides.length) {
      return null;
    }
    for (final element
        in presentation.slides[editorState.currentSlideIndex].elements) {
      if (element.id == id) return element;
    }
    return null;
  }

  Widget _buildSelectionBar(
    Presentation presentation,
    EditorState editorState,
  ) {
    final element = _selectedElement(presentation, editorState);
    if (element == null) return const SizedBox.shrink();
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final slideIndex = editorState.currentSlideIndex;
    final messenger = ScaffoldMessenger.of(context);

    void copy(bool cut) {
      editorNotifier.setClipboard(element.id, element: element);
      if (cut) {
        presNotifier.deleteElement(slideIndex, element.id);
        editorNotifier.selectElement(null);
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Cut. Use Home > Paste to place it.'),
            duration: Duration(milliseconds: 1200),
          ),
        );
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Copied. Use Home > Paste to place it.'),
            duration: Duration(milliseconds: 1100),
          ),
        );
      }
    }

    return Container(
      height: 48,
      decoration: const BoxDecoration(
        color: AppColors.surfaceAlt,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          children: [
            if (element.type == SlideElementType.table)
              _SelectionAction(
                icon: Icons.grid_on,
                label: 'Edit table',
                primary: true,
                onTap: () => showTableEditorSheet(
                  context,
                  slideIndex: slideIndex,
                  elementId: element.id,
                ),
              ),
            _SelectionAction(
              icon: Icons.copy_outlined,
              label: 'Copy',
              onTap: () => copy(false),
            ),
            _SelectionAction(
              icon: Icons.content_cut,
              label: 'Cut',
              onTap: () => copy(true),
            ),
            _SelectionAction(
              icon: Icons.copy_all_outlined,
              label: 'Duplicate',
              onTap: () {
                final copyElement = element.copyWith(
                  id: const Uuid().v4(),
                  x: (element.x + 24).clamp(0.0, 700.0),
                  y: (element.y + 24).clamp(0.0, 500.0),
                );
                presNotifier.addElement(slideIndex, copyElement);
                editorNotifier.selectElement(copyElement.id);
              },
            ),
            _SelectionAction(
              icon: Icons.delete_outline,
              label: 'Delete',
              danger: true,
              onTap: () {
                presNotifier.deleteElement(slideIndex, element.id);
                editorNotifier.selectElement(null);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(EditorState editorState, Presentation presentation) {
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final presenting =
        editorState.viewMode != EditorViewMode.normal &&
        editorState.viewMode != EditorViewMode.outline;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          _MobileBarButton(
            icon: _slidesExpanded
                ? Icons.view_carousel
                : Icons.view_carousel_outlined,
            label: 'Slides',
            badge:
                '${editorState.currentSlideIndex + 1}/${presentation.slides.length}',
            active: _slidesExpanded,
            onTap: () => setState(() => _slidesExpanded = !_slidesExpanded),
          ),
          _MobileBarButton(
            icon: Icons.edit_note,
            label: 'Notes',
            onTap: _openNotesSheet,
          ),
          if (presenting)
            _MobileBarButton(
              icon: Icons.edit_outlined,
              label: 'Normal',
              onTap: () => editorNotifier.setViewMode(EditorViewMode.normal),
            ),
        ],
      ),
    );
  }

  Future<void> _openCommandSheet() async {
    final tab = ref.read(ribbonControllerProvider).activeTab;
    if (tab == 'File') return;
    FocusManager.instance.primaryFocus?.unfocus();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return _MobileCommandSheet(
          tab: tab,
          onSelectTab: (next) {
            ref.read(ribbonControllerProvider.notifier).setTab(next);
            Navigator.of(sheetContext).pop();
            Future<void>.delayed(const Duration(milliseconds: 180), () {
              if (mounted) _openCommandSheet();
            });
          },
        );
      },
    );
  }

  Future<void> _openNotesSheet() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => const _MobileNotesSheet(),
    );
  }

  Future<void> _openSlideGrid() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceMuted,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SizedBox(
        height: mobileSheetHeight(context, fraction: 0.9),
        child: const _MobileSlideGridSheet(),
      ),
    );
  }

  Future<void> _openSlideMenu(int slideIndex) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        final presNotifier = ref.read(presentationControllerProvider.notifier);
        final editorNotifier = ref.read(editorControllerProvider.notifier);
        final deck = ref.read(presentationControllerProvider);
        final total = deck.slides.length;
        void close(VoidCallback action) {
          Navigator.of(sheetContext).pop();
          action();
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.add),
                title: const Text('New slide after this one'),
                onTap: () => close(() {
                  presNotifier.addSlide(insertAfterIndex: slideIndex);
                  editorNotifier.selectSlide(slideIndex + 1);
                }),
              ),
              ListTile(
                leading: const Icon(Icons.copy_all_outlined),
                title: const Text('Duplicate slide'),
                onTap: () =>
                    close(() => presNotifier.duplicateSlide(slideIndex)),
              ),
              ListTile(
                leading: const Icon(Icons.arrow_back),
                title: const Text('Move slide left'),
                enabled: slideIndex > 0,
                onTap: slideIndex == 0
                    ? null
                    : () => close(() {
                        presNotifier.reorderSlide(slideIndex, slideIndex - 1);
                        editorNotifier.selectSlide(slideIndex - 1);
                      }),
              ),
              ListTile(
                leading: const Icon(Icons.arrow_forward),
                title: const Text('Move slide right'),
                enabled: slideIndex < total - 1,
                onTap: slideIndex >= total - 1
                    ? null
                    : () => close(() {
                        presNotifier.reorderSlide(slideIndex, slideIndex + 2);
                        editorNotifier.selectSlide(
                          math.min(slideIndex + 1, total - 1),
                        );
                      }),
              ),
              ListTile(
                leading: Icon(
                  deck.slides[slideIndex].isHidden
                      ? Icons.visibility
                      : Icons.visibility_off_outlined,
                ),
                title: Text(
                  deck.slides[slideIndex].isHidden
                      ? 'Unhide slide'
                      : 'Hide slide',
                ),
                onTap: () =>
                    close(() => presNotifier.toggleSlideHidden(slideIndex)),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text(
                  'Delete slide',
                  style: TextStyle(color: Colors.red),
                ),
                enabled: total > 1,
                onTap: total <= 1
                    ? null
                    : () => close(() {
                        presNotifier.deleteSlide(slideIndex);
                        editorNotifier.selectSlide(math.max(0, slideIndex - 1));
                      }),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openPaneSheet(_MobilePane pane) async {
    if (_paneSheetVisible) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _paneSheetVisible = true;
    final Widget child;
    switch (pane) {
      case _MobilePane.comments:
        child = const CommentsPane();
      case _MobilePane.formatText:
        child = const FormatTextPane();
      case _MobilePane.selection:
        child = const SelectionPane();
      case _MobilePane.animation:
        child = const AnimationPane();
      case _MobilePane.thesaurus:
        child = const ThesaurusPane();
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SizedBox(
        height: mobileSheetHeight(context, fraction: 0.8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Editing panel',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close panel',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Align(alignment: Alignment.topLeft, child: child),
            ),
          ],
        ),
      ),
    );

    _paneSheetVisible = false;
    if (!mounted) return;
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    switch (pane) {
      case _MobilePane.comments:
        editorNotifier.toggleCommentsPane(false);
      case _MobilePane.formatText:
        editorNotifier.toggleFormatTextPane(false);
      case _MobilePane.selection:
        editorNotifier.toggleSelectionPane(false);
      case _MobilePane.animation:
        editorNotifier.toggleAnimationPane(false);
      case _MobilePane.thesaurus:
        editorNotifier.toggleThesaurusPane(false);
    }
  }
}

class _SelectionAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;
  final bool danger;

  const _SelectionAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger
        ? Colors.red
        : (primary ? AppColors.accent : AppColors.textSecondary);
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Material(
        color: primary ? AppColors.accentTint : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: primary ? AppColors.accentBorder : AppColors.border,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 17, color: color),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileEditorHeader extends ConsumerWidget {
  final Presentation presentation;
  const _MobileEditorHeader({required this.presentation});

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final current = ref.read(presentationControllerProvider);
    final messenger = ScaffoldMessenger.of(context);
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final saved = await DocumentService.save(current);
      if (saved == null || !context.mounted) return;
      ref.read(presentationControllerProvider.notifier).markSaved(saved);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Presentation saved'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Could not save the presentation: $error'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(presentationControllerProvider.notifier);
    final dirty = presentation.lastSavedAt == null;

    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Home',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 40, height: 40),
            padding: EdgeInsets.zero,
            onPressed: () => context.go('/home'),
            icon: const Icon(Icons.home_outlined, size: 21),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  presentation.title.replaceAll(' - ISPC POWER POINT', ''),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  dirty ? 'Not saved on this device yet' : 'Saved',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: dirty ? AppColors.accent : AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Undo',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 40, height: 40),
            padding: EdgeInsets.zero,
            onPressed: controller.canUndo ? controller.undo : null,
            icon: const Icon(Icons.undo, size: 20),
          ),
          IconButton(
            tooltip: 'Redo',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 40, height: 40),
            padding: EdgeInsets.zero,
            onPressed: controller.canRedo ? controller.redo : null,
            icon: const Icon(Icons.redo, size: 20),
          ),
          IconButton(
            tooltip: 'Save',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 40, height: 40),
            padding: EdgeInsets.zero,
            onPressed: () => _save(context, ref),
            icon: const Icon(
              Icons.save_outlined,
              size: 21,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileTabStrip extends StatelessWidget {
  final String activeTab;
  final ContextualTab contextualTab;
  final ValueChanged<String> onTabSelected;

  const _MobileTabStrip({
    required this.activeTab,
    required this.contextualTab,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final contextualTabs = <String>[
      if (contextualTab == ContextualTab.pictureFormat) 'Picture Format',
      if (contextualTab == ContextualTab.tableDesign) 'Table Design',
      if (contextualTab == ContextualTab.slideMaster) 'Slide Master',
    ];
    final tabs = [..._standardTabs, ...contextualTabs];

    return Container(
      height: 46,
      decoration: const BoxDecoration(
        color: AppColors.tabRow,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        itemCount: tabs.length,
        itemBuilder: (context, index) {
          final tab = tabs[index];
          final active = tab == activeTab;
          final isContextual = index >= _standardTabs.length;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 1),
            child: Material(
              color: active ? AppColors.surface : Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: active
                    ? const BorderSide(color: AppColors.border)
                    : BorderSide.none,
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => onTabSelected(tab),
                child: Container(
                  constraints: const BoxConstraints(minWidth: 52),
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: active
                            ? (isContextual
                                  ? AppColors.accent
                                  : AppColors.accent)
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Text(
                    tab,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: isContextual || (tab == 'File' && active)
                          ? AppColors.accent
                          : AppColors.text,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MobileCommandSheet extends StatelessWidget {
  final String tab;
  final ValueChanged<String> onSelectTab;

  const _MobileCommandSheet({required this.tab, required this.onSelectTab});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 50,
            padding: const EdgeInsets.only(left: 16, right: 4),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                const Icon(Icons.tune, size: 18, color: AppColors.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$tab commands',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close commands',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              children: [
                for (final item in _standardTabs)
                  if (item != 'File')
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        selected: item == tab,
                        onSelected: (_) => onSelectTab(item),
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          item,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ),
              ],
            ),
          ),
          SizedBox(
            height: 148,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: RibbonTabPanel(tab: tab, width: 2400),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 2, 16, 10),
            child: Text(
              'Swipe sideways for more commands. Tap a tab above to switch.',
              style: TextStyle(fontSize: 10.5, color: AppColors.textTertiary),
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileBarButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? badge;
  final bool active;
  final VoidCallback onTap;

  const _MobileBarButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.accent : AppColors.textSecondary;
    return Expanded(
      child: Material(
        color: active ? AppColors.accentTint : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(icon, size: 21, color: color),
                    if (badge != null)
                      Positioned(
                        right: -14,
                        top: -4,
                        child: Text(
                          badge!,
                          style: const TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileSlideGridSheet extends ConsumerWidget {
  const _MobileSlideGridSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 900 ? 6 : (width >= 640 ? 4 : 3);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Slides',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  presNotifier.addSlide();
                  editorNotifier.selectSlide(presentation.slides.length);
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('New'),
              ),
              IconButton(
                tooltip: 'Close',
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 10,
              mainAxisSpacing: 12,
              childAspectRatio: 1.05,
            ),
            itemCount: presentation.slides.length,
            itemBuilder: (context, index) {
              final selected = index == editorState.currentSlideIndex;
              return GestureDetector(
                onTap: () {
                  editorNotifier.selectSlide(index);
                  Navigator.of(context).pop();
                },
                onLongPress: () {
                  _MobileSlideGridSheet._showActions(context, ref, index);
                },
                child: Column(
                  children: [
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(
                            color: selected
                                ? AppColors.accent
                                : AppColors.borderStrong,
                            width: selected ? 2.5 : 1,
                          ),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: SizedBox(
                            width: 800,
                            height: 600,
                            child: SlidePreview(
                              presentation: presentation,
                              slide: presentation.slides[index],
                              showPlaceholders: false,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  static Future<void> _showActions(
    BuildContext context,
    WidgetRef ref,
    int index,
  ) async {
    final presentation = ref.read(presentationControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('New slide after this one'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                presNotifier.addSlide(insertAfterIndex: index);
                editorNotifier.selectSlide(index + 1);
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_all_outlined),
              title: const Text('Duplicate slide'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                presNotifier.duplicateSlide(index);
                editorNotifier.selectSlide(index + 1);
              },
            ),
            ListTile(
              leading: const Icon(Icons.arrow_back),
              title: const Text('Move slide left'),
              enabled: index > 0,
              onTap: index == 0
                  ? null
                  : () {
                      Navigator.of(sheetContext).pop();
                      presNotifier.reorderSlide(index, index - 1);
                      editorNotifier.selectSlide(index - 1);
                    },
            ),
            ListTile(
              leading: const Icon(Icons.arrow_forward),
              title: const Text('Move slide right'),
              enabled: index < presentation.slides.length - 1,
              onTap: index >= presentation.slides.length - 1
                  ? null
                  : () {
                      Navigator.of(sheetContext).pop();
                      presNotifier.reorderSlide(index, index + 2);
                      editorNotifier.selectSlide(
                        math.min(index + 1, presentation.slides.length - 1),
                      );
                    },
            ),
            ListTile(
              leading: Icon(
                presentation.slides[index].isHidden
                    ? Icons.visibility
                    : Icons.visibility_off_outlined,
              ),
              title: Text(
                presentation.slides[index].isHidden
                    ? 'Unhide slide'
                    : 'Hide slide',
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                presNotifier.toggleSlideHidden(index);
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text(
                'Delete slide',
                style: TextStyle(color: Colors.red),
              ),
              enabled: presentation.slides.length > 1,
              onTap: presentation.slides.length <= 1
                  ? null
                  : () {
                      Navigator.of(sheetContext).pop();
                      presNotifier.deleteSlide(index);
                      editorNotifier.selectSlide(math.max(0, index - 1));
                    },
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileNotesSheet extends ConsumerStatefulWidget {
  const _MobileNotesSheet();

  @override
  ConsumerState<_MobileNotesSheet> createState() => _MobileNotesSheetState();
}

class _MobileNotesSheetState extends ConsumerState<_MobileNotesSheet> {
  late final TextEditingController _controller;
  late final int _slideIndex;

  @override
  void initState() {
    super.initState();
    final presentation = ref.read(presentationControllerProvider);
    final editor = ref.read(editorControllerProvider);
    _slideIndex = editor.currentSlideIndex.clamp(
      0,
      math.max(0, presentation.slides.length - 1),
    );
    _controller = TextEditingController(
      text: presentation.slides[_slideIndex].notes,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context);
    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: SizedBox(
        height: math.min(
          320,
          (MediaQuery.sizeOf(context).height - viewInsets.bottom) * 0.6,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.edit_note,
                    color: AppColors.accent,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Speaker notes',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: TextField(
                  controller: _controller,
                  expands: true,
                  maxLines: null,
                  textAlignVertical: TextAlignVertical.top,
                  keyboardType: TextInputType.multiline,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Type notes for this slide...',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  onChanged: (value) {
                    ref
                        .read(presentationControllerProvider.notifier)
                        .updateSlideNotes(_slideIndex, value);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
