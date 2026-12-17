import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ribbon_group_box.dart';
import '../../../core/widgets/ribbon_large_button.dart';
import '../../../data/models/presentation.dart';
import '../../../data/models/slide.dart';
import '../../../services/document_service.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';
import '../../../state/recording_session_controller.dart';
import '../../export/export_dialog.dart';
import '../../record/recording_preview_dialog.dart';

class RecordTab extends ConsumerStatefulWidget {
  const RecordTab({super.key});

  @override
  ConsumerState<RecordTab> createState() => _RecordTabState();
}

class _RecordTabState extends ConsumerState<RecordTab> {
  final GlobalKey _micMenuKey = GlobalKey();
  final GlobalKey _cameraMenuKey = GlobalKey();
  final GlobalKey _micToggleMenuKey = GlobalKey();
  final GlobalKey _cameraToggleMenuKey = GlobalKey();

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  int _slideIndex(Presentation presentation) {
    if (presentation.slides.isEmpty) return 0;
    return ref
        .read(editorControllerProvider)
        .currentSlideIndex
        .clamp(0, presentation.slides.length - 1);
  }

  Slide? _currentSlide(Presentation presentation) {
    if (presentation.slides.isEmpty) return null;
    return presentation.slides[_slideIndex(presentation)];
  }

  void _openStudio({
    required int slide,
    required bool autoStart,
    bool fromBeginning = false,
  }) {
    final query = <String, String>{
      'slide': '$slide',
      if (autoStart) 'autostart': '1',
      if (fromBeginning) 'beginning': '1',
    };
    context.go(Uri(path: '/record-studio', queryParameters: query).toString());
  }

  Future<void> _preview(RecordingPreviewMode mode) async {
    final presentation = ref.read(presentationControllerProvider);
    if (ref.read(recordingSessionProvider).active) {
      _showMessage('Stop recording before previewing a slide.');
      return;
    }
    final index = _slideIndex(presentation);
    final slide = _currentSlide(presentation);
    final recording = slide?.recording;
    if (slide == null || recording == null) {
      _showMessage('This slide has no recording to preview.');
      return;
    }
    if (mode == RecordingPreviewMode.narration && !recording.hasNarration) {
      _showMessage('This slide has no narration.');
      return;
    }
    if (mode == RecordingPreviewMode.webcam && !recording.hasWebcam) {
      _showMessage('This slide has no camera recording.');
      return;
    }
    await showRecordingPreviewDialog(
      context,
      recording: recording,
      mode: mode,
      presentation: presentation,
      slide: slide,
      slideLabel: 'Slide ${index + 1}',
    );
  }

  Future<void> _deleteCurrentRecording() async {
    final presentation = ref.read(presentationControllerProvider);
    final slide = _currentSlide(presentation);
    if (slide == null) return;
    final index = _slideIndex(presentation);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete recording for slide ${index + 1}?'),
        content: const Text(
          'Narration, camera clips and the recorded timing for this slide '
          'will be removed from the presentation.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    ref
        .read(presentationControllerProvider.notifier)
        .clearSlideRecording(index);
    _showMessage('Recording deleted from slide ${index + 1}.');
  }

  Future<void> _clearAllRecordings() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear all recordings?'),
        content: const Text(
          'Narration, camera clips and timings will be removed from every '
          'slide. Slide content is not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    ref.read(presentationControllerProvider.notifier).clearAllRecordings();
    _showMessage('All recordings were cleared.');
  }

  Future<void> _saveRecorded({bool saveAs = false}) async {
    final presentation = ref.read(presentationControllerProvider);
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(saveAs ? 'Saving a copy.' : 'Saving presentation.'),
        duration: const Duration(seconds: 1),
      ),
    );
    try {
      final saved = await DocumentService.save(presentation, saveAs: saveAs);
      if (saved == null) {
        messenger.hideCurrentSnackBar();
        return;
      }
      ref.read(presentationControllerProvider.notifier).markSaved(saved);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Saved with narration, camera clips and slide timings: '
            '${saved.filePath}',
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (error) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text('The presentation could not be saved. $error')),
      );
    }
  }

  Future<void> _toggleMicrophone() async {
    final notifier = ref.read(recordingSessionProvider.notifier);
    var session = ref.read(recordingSessionProvider);
    if (!session.initialized) {
      await notifier.initialize();
      if (!mounted) return;
      session = ref.read(recordingSessionProvider);
    }
    if (!session.micAvailable) {
      _showMessage(
        'No microphone is available. Connect one or check Windows privacy '
        'settings. Slide timings can still be recorded.',
      );
      return;
    }
    final enable = !session.micEnabled;
    await notifier.setMicEnabled(enable);
    _showMessage(
      enable
          ? 'Microphone enabled. It will be used the next time you record.'
          : 'Microphone muted. Narration will not be captured.',
    );
  }

  Future<void> _toggleCamera() async {
    final notifier = ref.read(recordingSessionProvider.notifier);
    var session = ref.read(recordingSessionProvider);
    if (!session.initialized) {
      await notifier.initialize();
      if (!mounted) return;
      session = ref.read(recordingSessionProvider);
    }
    if (!session.cameraAvailable) {
      _showMessage(
        'No camera was found. Connect a webcam or check Windows privacy '
        'settings.',
      );
      return;
    }
    final enable = !session.cameraEnabled;
    notifier.setCameraPreference(enable);
    _showMessage(
      enable
          ? 'Camera enabled. The live preview opens in Record Studio.'
          : 'Camera disabled. Webcam video will not be recorded.',
    );
  }

  Future<void> _showMicrophoneMenu() async {
    final notifier = ref.read(recordingSessionProvider.notifier);
    var session = ref.read(recordingSessionProvider);
    if (!session.initialized) {
      await notifier.initialize();
      if (!mounted) return;
      session = ref.read(recordingSessionProvider);
    }
    if (!mounted) return;
    final position = _menuPosition(_micMenuKey);
    final selection = await showMenu<String>(
      context: context,
      position: position,
      items: [
        PopupMenuItem<String>(
          enabled: session.micAvailable,
          value: '__toggle__',
          child: Text(
            session.micEnabled ? 'Turn microphone off' : 'Turn microphone on',
          ),
        ),
        const PopupMenuDivider(),
        if (session.microphones.isEmpty)
          const PopupMenuItem<String>(
            enabled: false,
            child: Text('No microphone detected'),
          )
        else
          for (final device in session.microphones)
            PopupMenuItem<String>(
              value: 'mic:${device.id}',
              child: Row(
                children: [
                  Icon(
                    device.id == session.selectedMicrophoneId
                        ? Icons.check
                        : Icons.mic_none,
                    size: 16,
                    color: device.id == session.selectedMicrophoneId
                        ? AppColors.mainButton
                        : Colors.black54,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      device.label.trim().isEmpty
                          ? 'Microphone ${device.id}'
                          : device.label.trim(),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
        if (session.microphones.isEmpty)
          const PopupMenuItem<String>(
            value: '__refresh__',
            child: Text('Search for microphones'),
          ),
      ],
    );
    if (selection == null || !mounted) return;
    if (selection == '__toggle__') {
      await notifier.setMicEnabled(!session.micEnabled);
    } else if (selection == '__refresh__') {
      await notifier.refreshDevices();
      _showMessage('Audio devices refreshed.');
    } else if (selection.startsWith('mic:')) {
      await notifier.selectMicrophone(selection.substring(4));
    }
  }

  Future<void> _showCameraMenu() async {
    final notifier = ref.read(recordingSessionProvider.notifier);
    var session = ref.read(recordingSessionProvider);
    if (!session.initialized) {
      await notifier.initialize();
      if (!mounted) return;
      session = ref.read(recordingSessionProvider);
    }
    if (!mounted) return;
    final position = _menuPosition(_cameraMenuKey);
    final selection = await showMenu<String>(
      context: context,
      position: position,
      items: [
        PopupMenuItem<String>(
          enabled: session.cameraAvailable,
          value: '__toggle__',
          child: Text(
            session.cameraEnabled ? 'Turn camera off' : 'Turn camera on',
          ),
        ),
        const PopupMenuDivider(),
        if (session.cameras.isEmpty)
          const PopupMenuItem<String>(
            enabled: false,
            child: Text('No camera detected'),
          )
        else
          for (final camera in session.cameras)
            PopupMenuItem<String>(
              value: 'camera:${camera.name}',
              child: Row(
                children: [
                  Icon(
                    camera.name == session.selectedCameraName
                        ? Icons.check
                        : Icons.videocam_outlined,
                    size: 16,
                    color: camera.name == session.selectedCameraName
                        ? AppColors.mainButton
                        : Colors.black54,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      camera.name.trim().isEmpty
                          ? 'Camera'
                          : camera.name.trim(),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
        if (session.cameras.isEmpty)
          const PopupMenuItem<String>(
            value: '__refresh__',
            child: Text('Search for cameras'),
          ),
      ],
    );
    if (selection == null || !mounted) return;
    if (selection == '__toggle__') {
      notifier.setCameraPreference(!session.cameraEnabled);
    } else if (selection == '__refresh__') {
      await notifier.refreshDevices();
      _showMessage('Camera devices refreshed.');
    } else if (selection.startsWith('camera:')) {
      notifier.selectCameraPreference(selection.substring(7));
    }
  }

  RelativeRect _menuPosition(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) {
      return const RelativeRect.fromLTRB(300, 140, 0, 0);
    }
    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
    final bottomRight = box.localToGlobal(
      box.size.bottomRight(Offset.zero),
      ancestor: overlay,
    );
    return RelativeRect.fromRect(
      Rect.fromPoints(topLeft, bottomRight),
      Offset.zero & overlay.size,
    );
  }

  @override
  Widget build(BuildContext context) {
    final presentation = ref.watch(presentationControllerProvider);
    final session = ref.watch(recordingSessionProvider);
    final slide = _currentSlide(presentation);
    final recording = slide?.recording;
    final active = session.active;
    final hasRecording = recording?.hasMedia == true;
    final hasTiming =
        slide?.recording != null || slide?.rehearsedDurationMs != null;
    final hasAnyRecording = presentation.slides.any(
      (item) => item.recording != null || item.rehearsedDurationMs != null,
    );
    return Container(
      height: 128,
      color: AppColors.ribbon,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: SizedBox(
          height: 124,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RibbonGroupBox(
                title: 'Recording',
                height: 124,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RibbonLargeButton(
                      icon: Icons.slideshow_outlined,
                      label: 'From\nBeginning',
                      onPressed: () => _openStudio(
                        slide: 0,
                        autoStart: true,
                        fromBeginning: true,
                      ),
                    ),
                    RibbonLargeButton(
                      icon: Icons.play_circle_outline,
                      label: 'From Current\nSlide',
                      onPressed: () => _openStudio(
                        slide: _slideIndex(presentation),
                        autoStart: true,
                      ),
                    ),
                    RibbonLargeButton(
                      icon: Icons.video_camera_front_outlined,
                      label: 'Record\nStudio',
                      onPressed: () => _openStudio(
                        slide: _slideIndex(presentation),
                        autoStart: false,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              RibbonGroupBox(
                title: 'Audio & Camera',
                height: 124,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 99,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            iconSize: 28,
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            padding: EdgeInsets.zero,
                            tooltip: 'Microphone',
                            icon: Icon(
                              session.micEnabled
                                  ? Icons.mic_rounded
                                  : Icons.mic_off_rounded,
                            ),
                            onPressed: _toggleMicrophone,
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Microphone',
                                  style: TextStyle(fontSize: 11),
                                ),
                                PopupMenuButton<String>(
                                  key: _micToggleMenuKey,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 24,
                                    minHeight: 24,
                                  ),
                                  icon: const Icon(
                                    Icons.arrow_drop_down,
                                    size: 22,
                                  ),
                                  tooltip: 'Microphone options',
                                  onSelected: (value) {
                                    if (value == 'on' && !session.micEnabled) {
                                      _toggleMicrophone();
                                    } else if (value == 'off' &&
                                        session.micEnabled) {
                                      _toggleMicrophone();
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'on',
                                      child: Text('On'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'off',
                                      child: Text('Off'),
                                    ),
                                  ],
                                ),
                                IconButton(
                                  key: _micMenuKey,
                                  iconSize: 16,
                                  constraints: const BoxConstraints(
                                    minWidth: 24,
                                    minHeight: 24,
                                  ),
                                  padding: EdgeInsets.zero,
                                  tooltip: 'Select microphone device',
                                  icon: const Icon(
                                    Icons.settings_voice_outlined,
                                  ),
                                  onPressed: _showMicrophoneMenu,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 99,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            iconSize: 28,
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            padding: EdgeInsets.zero,
                            tooltip: 'Camera',
                            icon: Icon(
                              session.cameraEnabled
                                  ? Icons.videocam_rounded
                                  : Icons.videocam_off_rounded,
                            ),
                            onPressed: _toggleCamera,
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Camera',
                                  style: TextStyle(fontSize: 11),
                                ),
                                PopupMenuButton<String>(
                                  key: _cameraToggleMenuKey,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 24,
                                    minHeight: 24,
                                  ),
                                  icon: const Icon(
                                    Icons.arrow_drop_down,
                                    size: 22,
                                  ),
                                  tooltip: 'Camera options',
                                  onSelected: (value) {
                                    if (value == 'on' &&
                                        !session.cameraEnabled) {
                                      _toggleCamera();
                                    } else if (value == 'off' &&
                                        session.cameraEnabled) {
                                      _toggleCamera();
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'on',
                                      child: Text('On'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'off',
                                      child: Text('Off'),
                                    ),
                                  ],
                                ),
                                IconButton(
                                  key: _cameraMenuKey,
                                  iconSize: 16,
                                  constraints: const BoxConstraints(
                                    minWidth: 24,
                                    minHeight: 24,
                                  ),
                                  padding: EdgeInsets.zero,
                                  tooltip: 'Select camera device',
                                  icon: const Icon(
                                    Icons.video_settings_outlined,
                                  ),
                                  onPressed: _showCameraMenu,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              RibbonGroupBox(
                title: 'More',
                height: 124,
                child: SizedBox(
                  width: 100,
                  child: Center(
                    child: PopupMenuButton<String>(
                      tooltip: 'More recording options',
                      onSelected: (value) {
                        if (value == 'narration') {
                          _preview(RecordingPreviewMode.narration);
                        } else if (value == 'camera') {
                          _preview(RecordingPreviewMode.webcam);
                        } else if (value == 'replay') {
                          _preview(RecordingPreviewMode.combined);
                        } else if (value == 'delete') {
                          _deleteCurrentRecording();
                        } else if (value == 'clear') {
                          _clearAllRecordings();
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'narration',
                          enabled: !active && recording?.hasNarration == true,
                          child: const Text('Preview Narration'),
                        ),
                        PopupMenuItem(
                          value: 'camera',
                          enabled: !active && recording?.hasWebcam == true,
                          child: const Text('Preview Camera'),
                        ),
                        PopupMenuItem(
                          value: 'replay',
                          enabled: !active && hasRecording,
                          child: const Text('Replay Slide'),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          enabled: !active && hasTiming,
                          child: const Text('Delete Recording'),
                        ),
                        PopupMenuItem(
                          value: 'clear',
                          enabled: !active && hasAnyRecording,
                          child: const Text('Clear All Recordings'),
                        ),
                      ],
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.more_horiz, size: 30),
                          SizedBox(height: 5),
                          Text(
                            'More Options',
                            style: TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              RibbonGroupBox(
                title: 'Export',
                height: 124,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RibbonLargeButton(
                      icon: Icons.save_outlined,
                      label: 'Save\nRecorded',
                      onPressed: active ? null : () => _saveRecorded(),
                    ),
                    RibbonLargeButton(
                      icon: Icons.file_copy_outlined,
                      label: 'Save As\nCopy',
                      onPressed: active
                          ? null
                          : () => _saveRecorded(saveAs: true),
                    ),
                    RibbonLargeButton(
                      icon: Icons.ios_share_outlined,
                      label: 'Export\nDeck',
                      onPressed: active
                          ? null
                          : () => showDialog(
                              context: context,
                              builder: (_) => const ExportDialog(),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
