import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:screen_retriever/screen_retriever.dart';

import '../../../core/responsive/app_layout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ribbon_group_box.dart';
import '../../../core/widgets/ribbon_large_button.dart';
import '../../../core/widgets/ribbon_small_button.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';
import '../../../state/settings_controller.dart';

class SlideshowTab extends ConsumerWidget {
  const SlideshowTab({super.key});

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  int _currentSlideIndex(WidgetRef ref) {
    final presentation = ref.read(presentationControllerProvider);
    if (presentation.slides.isEmpty) return 0;
    final index = ref.read(editorControllerProvider).currentSlideIndex;
    return index.clamp(0, presentation.slides.length - 1);
  }

  void _startShow(BuildContext context, WidgetRef ref, int fromIndex) {
    final presentation = ref.read(presentationControllerProvider);
    if (presentation.slides.isEmpty) {
      _snack(context, 'Add a slide before starting the slide show.');
      return;
    }
    final idx = fromIndex.clamp(0, presentation.slides.length - 1);
    context.go('/present-mode?slide=$idx');
  }

  Future<void> _showSetupDialog(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsControllerProvider);
    var type = settings.slideShowType;
    var loop = settings.slideShowLoop;
    var narration = settings.slideShowNarration;
    var animation = settings.slideShowAnimation;
    var manualAdvance = !settings.slideShowUseTimings;
    var presenterView = settings.slideShowPresenterView;
    var showMediaControls = settings.slideShowMediaControls;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text(
            'Set Up Show',
            style: TextStyle(fontFamily: 'Segoe UI', fontSize: 16),
          ),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 460,
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Show type',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  RadioGroup<SlideShowType>(
                    groupValue: type,
                    onChanged: (v) => setLocal(() => type = v!),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RadioListTile<SlideShowType>(
                          dense: true,
                          value: SlideShowType.presentedBySpeaker,
                          title: const Text(
                            'Presented by a speaker (full screen)',
                          ),
                        ),
                        RadioListTile<SlideShowType>(
                          dense: true,
                          value: SlideShowType.browsedByIndividual,
                          title: const Text(
                            'Browsed by an individual (window)',
                          ),
                        ),
                        RadioListTile<SlideShowType>(
                          dense: true,
                          value: SlideShowType.browsedAtKiosk,
                          title: const Text('Browsed at a kiosk (full screen)'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Show options',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: loop,
                    title: const Text('Loop continuously until \'Esc\''),
                    onChanged: (v) => setLocal(() => loop = v ?? false),
                  ),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: !narration,
                    title: const Text('Show without narration'),
                    onChanged: (v) => setLocal(() => narration = !(v ?? false)),
                  ),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: !animation,
                    title: const Text('Show without animation'),
                    onChanged: (v) => setLocal(() => animation = !(v ?? false)),
                  ),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: showMediaControls,
                    title: const Text('Show media controls'),
                    onChanged: (v) =>
                        setLocal(() => showMediaControls = v ?? true),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Advance slides',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  RadioGroup<bool>(
                    groupValue: manualAdvance,
                    onChanged: (v) => setLocal(() => manualAdvance = v!),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RadioListTile<bool>(
                          dense: true,
                          value: true,
                          title: const Text('Manually'),
                        ),
                        RadioListTile<bool>(
                          dense: true,
                          value: false,
                          title: const Text('Using timings, if present'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: presenterView,
                    title: const Text('Use Presenter View'),
                    onChanged: (v) => setLocal(() => presenterView = v ?? true),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final notifier = ref.read(settingsControllerProvider.notifier);
                await notifier.setSlideShowType(type);
                await notifier.setSlideShowLoop(loop);
                await notifier.setSlideShowNarration(narration);
                await notifier.setSlideShowAnimation(animation);
                await notifier.setSlideShowUseTimings(!manualAdvance);
                await notifier.setSlideShowPresenterView(presenterView);
                await notifier.setSlideShowMediaControls(showMediaControls);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCustomShowDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final presentation = ref.read(presentationControllerProvider);
    if (presentation.slides.isEmpty) {
      _snack(context, 'There are no slides to show.');
      return;
    }
    final selected = <int>{
      for (var i = 0; i < presentation.slides.length; i++)
        if (!presentation.slides[i].isHidden) i,
    };
    if (selected.isEmpty) {
      for (var i = 0; i < presentation.slides.length; i++) {
        selected.add(i);
      }
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text(
            'Custom Slide Show',
            style: TextStyle(fontFamily: 'Segoe UI', fontSize: 16),
          ),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 420,
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.55,
            ),
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select slides to include in the custom show:',
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: presentation.slides.length,
                      itemBuilder: (ctx, index) {
                        final slide = presentation.slides[index];
                        final title = _slideTitle(slide, index);
                        final checked = selected.contains(index);
                        return CheckboxListTile(
                          dense: true,
                          value: checked,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            '${index + 1}. $title${slide.isHidden ? ' (hidden)' : ''}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          onChanged: (v) => setLocal(() {
                            if (v == true) {
                              selected.add(index);
                            } else if (selected.length > 1) {
                              selected.remove(index);
                            }
                          }),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final indices = selected.toList()..sort();
                Navigator.pop(ctx);
                if (indices.isEmpty) return;
                context.go(
                  '/present-mode?slide=${indices.first}&custom=${indices.join(',')}',
                );
              },
              child: const Text('Start Show'),
            ),
          ],
        ),
      ),
    );
  }

  String _slideTitle(dynamic slide, int index) {
    try {
      final elements = slide.elements as List;
      for (final el in elements) {
        final text = (el.text as String?)?.trim() ?? '';
        if (text.isNotEmpty) {
          return text.length > 36 ? '${text.substring(0, 33)}...' : text;
        }
      }
    } catch (_) {}
    return 'Slide ${index + 1}';
  }

  Future<void> _showRecordDialog(
    BuildContext context,
    WidgetRef ref, {
    bool mobile = false,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Record Slide Show',
          style: TextStyle(fontFamily: 'Segoe UI', fontSize: 16),
        ),
        content: SizedBox(
          width: 420,
          child: Text(
            mobile
                ? 'Record narration, camera and slide timings, then return '
                      'to the editor with the recording saved in the deck.'
                : 'Record slide timings for this presentation. Narration audio '
                      'capture is not available in this build; timings and '
                      'slide navigation will be recorded.',
            style: const TextStyle(fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go(
                mobile
                    ? '/record-studio?slide=0&beginning=1'
                    : '/rehearse?slide=0&record=1',
              );
            },
            child: const Text('From Beginning'),
          ),
          FilledButton(
            onPressed: () {
              final idx = _currentSlideIndex(ref);
              Navigator.pop(ctx);
              context.go(
                mobile
                    ? '/record-studio?slide=$idx'
                    : '/rehearse?slide=$idx&record=1',
              );
            },
            child: const Text('From Current Slide'),
          ),
        ],
      ),
    );
  }

  Future<void> _showSubtitleDialog(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsControllerProvider);
    var enabled = settings.slideShowSubtitles;
    var style = settings.slideShowSubtitleStyle;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text(
            'Subtitle Settings',
            style: TextStyle(fontFamily: 'Segoe UI', fontSize: 16),
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: enabled,
                  title: const Text('Always Use Subtitles'),
                  onChanged: (v) => setLocal(() => enabled = v),
                ),
                const SizedBox(height: 8),
                const Text('Subtitle position'),
                const SizedBox(height: 4),
                DropdownButton<String>(
                  value: style,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                      value: 'Below Slide',
                      child: Text('Below Slide'),
                    ),
                    DropdownMenuItem(
                      value: 'Bottom (Overlaid)',
                      child: Text('Bottom (Overlaid)'),
                    ),
                    DropdownMenuItem(
                      value: 'Top (Overlaid)',
                      child: Text('Top (Overlaid)'),
                    ),
                  ],
                  onChanged: (v) => setLocal(() => style = v ?? style),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Live spoken-word captions require a speech recognition source. '
                  'These settings are saved and applied when captions are available.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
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
            FilledButton(
              onPressed: () async {
                final notifier = ref.read(settingsControllerProvider.notifier);
                await notifier.setSlideShowSubtitles(enabled);
                await notifier.setSlideShowSubtitleStyle(style);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final settings = ref.watch(settingsControllerProvider);
    final slideIndex = presentation.slides.isEmpty
        ? -1
        : editorState.currentSlideIndex.clamp(
            0,
            presentation.slides.length - 1,
          );
    final isHidden =
        slideIndex >= 0 && presentation.slides[slideIndex].isHidden;
    final mobile = useMobileLayout(context);

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: SizedBox(
        height: 128,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            RibbonGroupBox(
              title: 'Start Slide Show',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RibbonLargeButton(
                    label: 'From\nBeginning',
                    icon: Icons.play_arrow_rounded,
                    width: 64,
                    onPressed: () => _startShow(context, ref, 0),
                  ),
                  RibbonLargeButton(
                    label: 'From Current\nSlide',
                    icon: Icons.slideshow_outlined,
                    width: 72,
                    onPressed: () =>
                        _startShow(context, ref, _currentSlideIndex(ref)),
                  ),
                  if (!mobile)
                    RibbonLargeButton(
                      label: 'Present in\nTeams',
                      icon: Icons.groups_outlined,
                      width: 64,
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Present in Teams'),
                          content: const Text(
                            'Microsoft Teams presentation is not configured in this build. '
                            'Use From Beginning or From Current Slide to present locally.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  RibbonLargeButton(
                    label: 'Custom Slide\nShow',
                    icon: Icons.playlist_play_outlined,
                    width: 72,
                    onPressed: () => _showCustomShowDialog(context, ref),
                  ),
                ],
              ),
            ),
            RibbonGroupBox(
              title: 'Set Up',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      RibbonLargeButton(
                        label: 'Set Up\nSlide Show',
                        icon: Icons.settings_outlined,
                        width: 66,
                        onPressed: () => _showSetupDialog(context, ref),
                      ),
                    ],
                  ),
                  const SizedBox(width: 2),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RibbonSmallButton(
                        label: isHidden ? 'Unhide Slide' : 'Hide Slide',
                        icon: isHidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        onPressed: slideIndex < 0
                            ? null
                            : () {
                                ref
                                    .read(
                                      presentationControllerProvider.notifier,
                                    )
                                    .toggleSlideHidden(slideIndex);
                                _snack(
                                  context,
                                  isHidden
                                      ? 'Slide is now visible in Slide Show.'
                                      : 'Slide hidden from Slide Show.',
                                );
                              },
                      ),
                      RibbonSmallButton(
                        label: 'Rehearse Timings',
                        icon: Icons.timer_outlined,
                        onPressed: () => context.go(
                          '/rehearse?slide=${_currentSlideIndex(ref)}',
                        ),
                      ),
                      RibbonSmallButton(
                        label: 'Record Slide Show',
                        icon: Icons.fiber_manual_record,
                        onPressed: () =>
                            _showRecordDialog(context, ref, mobile: mobile),
                      ),
                    ],
                  ),
                  const SizedBox(width: 4),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _toggleRow(
                        label: 'Play Narrations',
                        value: settings.slideShowNarration,
                        onChanged: (v) => ref
                            .read(settingsControllerProvider.notifier)
                            .setSlideShowNarration(v),
                      ),
                      _toggleRow(
                        label: 'Use Timings',
                        value: settings.slideShowUseTimings,
                        onChanged: (v) => ref
                            .read(settingsControllerProvider.notifier)
                            .setSlideShowUseTimings(v),
                      ),
                      _toggleRow(
                        label: 'Show Media Controls',
                        value: settings.slideShowMediaControls,
                        onChanged: (v) => ref
                            .read(settingsControllerProvider.notifier)
                            .setSlideShowMediaControls(v),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (!mobile)
              RibbonGroupBox(
                title: 'Monitors',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 60,
                              child: Text(
                                'Monitor:',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontFamily: 'Segoe UI',
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                            const _MonitorSelector(),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 60,
                              child: Text(
                                'Resolution:',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontFamily: 'Segoe UI',
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                            _dropdown(
                              value: settings.slideShowResolution,
                              width: 132,
                              items: const [
                                'Use Current Resolution',
                                '1024x768',
                                '1280x720',
                                '1920x1080',
                              ],
                              onChanged: (v) => ref
                                  .read(settingsControllerProvider.notifier)
                                  .setSlideShowResolution(v),
                            ),
                          ],
                        ),
                        _toggleRow(
                          label: 'Use Presenter View',
                          value: settings.slideShowPresenterView,
                          onChanged: (v) => ref
                              .read(settingsControllerProvider.notifier)
                              .setSlideShowPresenterView(v),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            RibbonGroupBox(
              title: 'Captions & Subtitles',
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _toggleRow(
                    label: 'Always Use Subtitles',
                    value: settings.slideShowSubtitles,
                    onChanged: (v) => ref
                        .read(settingsControllerProvider.notifier)
                        .setSlideShowSubtitles(v),
                  ),
                  const SizedBox(height: 4),
                  RibbonSmallButton(
                    label: 'Subtitle Settings',
                    icon: Icons.subtitles_outlined,
                    onPressed: () => _showSubtitleDialog(context, ref),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toggleRow({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: Checkbox(
              value: value,
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              onChanged: (v) => onChanged(v ?? false),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 10.5),
          ),
        ],
      ),
    );
  }

  Widget _dropdown({
    required String value,
    required double width,
    required List<String> items,
    required ValueChanged<String> onChanged,
  }) {
    final safeValue = items.contains(value) ? value : items.first;
    return Container(
      width: width,
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.borderStrong),
        borderRadius: BorderRadius.circular(4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: safeValue,
          isDense: true,
          isExpanded: true,
          style: const TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 11,
            color: AppColors.text,
          ),
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class _DisplaysInfo {
  final List<Display> displays;
  final String? primaryId;

  const _DisplaysInfo({required this.displays, this.primaryId});
}

/// Lists the displays reported by the operating system. Falling back to the
/// automatic option keeps the ribbon usable on systems without monitor
/// information.
class _MonitorSelector extends ConsumerStatefulWidget {
  const _MonitorSelector();

  @override
  ConsumerState<_MonitorSelector> createState() => _MonitorSelectorState();
}

class _MonitorSelectorState extends ConsumerState<_MonitorSelector> {
  late final Future<_DisplaysInfo> _displaysFuture = _loadDisplays();

  Future<_DisplaysInfo> _loadDisplays() async {
    try {
      final displays = await screenRetriever.getAllDisplays();
      String? primaryId;
      try {
        primaryId = (await screenRetriever.getPrimaryDisplay()).id;
      } catch (_) {}
      return _DisplaysInfo(displays: displays, primaryId: primaryId);
    } catch (_) {
      return const _DisplaysInfo(displays: []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    return FutureBuilder<_DisplaysInfo>(
      future: _displaysFuture,
      builder: (context, snapshot) {
        final info = snapshot.data;
        final displays = info?.displays ?? const <Display>[];
        final labels = <String, String>{'Automatic': 'Automatic'};
        for (var i = 0; i < displays.length; i++) {
          final primary = displays[i].id == info?.primaryId;
          labels[displays[i].id] =
              'Display ${i + 1}${primary ? ' (Primary)' : ''}';
        }
        final value = labels.containsKey(settings.slideShowMonitor)
            ? settings.slideShowMonitor
            : 'Automatic';
        return Container(
          width: 132,
          height: 24,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.borderStrong),
            borderRadius: BorderRadius.circular(4),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isDense: true,
              isExpanded: true,
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 11,
                color: AppColors.text,
              ),
              items: labels.entries
                  .map(
                    (entry) => DropdownMenuItem(
                      value: entry.key,
                      child: Text(
                        entry.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  ref
                      .read(settingsControllerProvider.notifier)
                      .setSlideShowMonitor(v);
                }
              },
            ),
          ),
        );
      },
    );
  }
}
