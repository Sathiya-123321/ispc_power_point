import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/app_layout.dart';
import '../../core/theme/app_colors.dart';
import '../../state/settings_controller.dart';

/// Real, persisted editor and slide-show settings.
///
/// Every switch below writes straight through [SettingsController] to
/// shared_preferences, so the values survive restarts and are shared by the
/// ribbon commands that use the same provider.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);
    final mobile = useMobileLayout(context);

    return Scaffold(
      backgroundColor: AppColors.backdrop,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              height: 56,
              padding: EdgeInsets.symmetric(horizontal: mobile ? 4 : 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back to Home',
                    onPressed: () => context.go('/home'),
                    icon: const Icon(Icons.arrow_back, size: 20),
                  ),
                  const SizedBox(width: 4),
                  const Expanded(
                    child: Text(
                      'Settings',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/home'),
                    child: const Text(
                      'Done',
                      style: TextStyle(fontFamily: 'Segoe UI'),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(mobile ? 12 : 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _section(
                          title: 'Editor',
                          subtitle:
                              'Canvas aids that help line up slide objects.',
                          children: [
                            SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              secondary: const Icon(
                                Icons.grid_on,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                              title: const Text('Show gridlines'),
                              subtitle: const Text(
                                'Display the 20-unit drawing grid on slides.',
                              ),
                              value: settings.showGrid,
                              onChanged: notifier.setShowGrid,
                            ),
                            SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              secondary: const Icon(
                                Icons.straighten,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                              title: const Text('Snap objects to grid'),
                              subtitle: const Text(
                                'Drags and resizes align to the nearest grid line.',
                              ),
                              value: settings.snapToGrid,
                              onChanged: notifier.setSnapToGrid,
                            ),
                            SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              secondary: const Icon(
                                Icons.save_outlined,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                              title: const Text('Autosave'),
                              subtitle: const Text(
                                'Keep a local backup while you work.',
                              ),
                              value: settings.autosaveEnabled,
                              onChanged: notifier.setAutosaveEnabled,
                            ),
                            if (settings.autosaveEnabled)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  12,
                                ),
                                child: DropdownButtonFormField<int>(
                                  initialValue: settings.autosaveSeconds,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Autosave interval',
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                  items: const [15, 30, 60, 120, 300, 600]
                                      .map(
                                        (seconds) => DropdownMenuItem<int>(
                                          value: seconds,
                                          child: Text(
                                            seconds < 60
                                                ? '$seconds seconds'
                                                : '${seconds ~/ 60} minute${seconds == 60 ? '' : 's'}',
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      notifier.setAutosaveSeconds(value);
                                    }
                                  },
                                ),
                              ),
                          ],
                        ),
                        _section(
                          title: 'Slide Show',
                          subtitle: 'Defaults used when a presentation starts.',
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                              child: DropdownButtonFormField<SlideShowType>(
                                initialValue: settings.slideShowType,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Show type',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: SlideShowType.presentedBySpeaker,
                                    child: Text('Presented by a speaker'),
                                  ),
                                  DropdownMenuItem(
                                    value: SlideShowType.browsedByIndividual,
                                    child: Text(
                                      'Browsed by an individual (window)',
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: SlideShowType.browsedAtKiosk,
                                    child: Text('Browsed at a kiosk'),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value != null) {
                                    notifier.setSlideShowType(value);
                                  }
                                },
                              ),
                            ),
                            SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              secondary: const Icon(
                                Icons.repeat,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                              title: const Text('Loop continuously'),
                              subtitle: const Text(
                                'Restart from the first slide after the last.',
                              ),
                              value: settings.slideShowLoop,
                              onChanged: notifier.setSlideShowLoop,
                            ),
                            SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              secondary: const Icon(
                                Icons.mic_none,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                              title: const Text('Play narration'),
                              subtitle: const Text(
                                'Play recorded narration with the slide show.',
                              ),
                              value: settings.slideShowNarration,
                              onChanged: notifier.setSlideShowNarration,
                            ),
                            SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              secondary: const Icon(
                                Icons.animation,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                              title: const Text('Play animations'),
                              subtitle: const Text(
                                'Run entrance and emphasis effects.',
                              ),
                              value: settings.slideShowAnimation,
                              onChanged: notifier.setSlideShowAnimation,
                            ),
                            SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              secondary: const Icon(
                                Icons.play_circle_outline,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                              title: const Text('Show media controls'),
                              subtitle: const Text(
                                'Display play and pause controls on media.',
                              ),
                              value: settings.slideShowMediaControls,
                              onChanged: notifier.setSlideShowMediaControls,
                            ),
                            SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              secondary: const Icon(
                                Icons.timer_outlined,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                              title: const Text('Use recorded timings'),
                              subtitle: const Text(
                                'Advance slides automatically at recorded times.',
                              ),
                              value: settings.slideShowUseTimings,
                              onChanged: notifier.setSlideShowUseTimings,
                            ),
                            SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              secondary: const Icon(
                                Icons.present_to_all,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                              title: const Text('Presenter view'),
                              subtitle: const Text(
                                'Show speaker notes and the next slide.',
                              ),
                              value: settings.slideShowPresenterView,
                              onChanged: notifier.setSlideShowPresenterView,
                            ),
                          ],
                        ),
                        _section(
                          title: 'Captions',
                          subtitle:
                              'Saved preferences for spoken-word captions.',
                          children: [
                            SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              secondary: const Icon(
                                Icons.subtitles_outlined,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                              title: const Text('Always use subtitles'),
                              subtitle: const Text(
                                'Captions are shown when a speech source is available.',
                              ),
                              value: settings.slideShowSubtitles,
                              onChanged: notifier.setSlideShowSubtitles,
                            ),
                            if (settings.slideShowSubtitles)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  12,
                                ),
                                child: DropdownButtonFormField<String>(
                                  initialValue: settings.slideShowSubtitleStyle,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Subtitle position',
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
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
                                  onChanged: (value) {
                                    if (value != null) {
                                      notifier.setSlideShowSubtitleStyle(value);
                                    }
                                  },
                                ),
                              ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Display, monitor and resolution choices live '
                                  'in the Slide Show tab of the editor. Changes '
                                  'here are saved automatically on this device.',
                                  style: TextStyle(
                                    fontFamily: 'Segoe UI',
                                    fontSize: 11.5,
                                    height: 1.4,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section({
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          ...children,
        ],
      ),
    );
  }
}
