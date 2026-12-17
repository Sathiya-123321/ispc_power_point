import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../data/models/slide_recording.dart';
import 'presentation_controller.dart';

/// Immutable snapshot of the Record workspace for the current app session.
class RecordingSessionState {
  /// Device discovery has completed at least once.
  final bool initialized;

  /// A recording pass is running (including while paused).
  final bool active;
  final bool paused;

  /// Device discovery or starting the capture pipeline is in progress.
  final bool busy;

  /// A camera is being opened, switched off, or disposed.
  final bool cameraBusy;

  final int slideIndex;
  final int slideElapsedMs;
  final int sessionElapsedMs;

  /// Normalised input level, 0 when the microphone is silent or disabled.
  final double amplitude;

  /// Raw input level in dBFS (-80..0) for the numeric readout.
  final double amplitudeDb;

  final bool micEnabled;
  final bool cameraEnabled;
  final bool micAvailable;
  final bool cameraAvailable;

  final List<InputDevice> microphones;
  final String? selectedMicrophoneId;
  final List<CameraDescription> cameras;
  final String? selectedCameraName;

  /// Live controller used by the studio's camera preview.
  final CameraController? cameraController;

  /// Number of completed audio/webcam segments captured for the current slide.
  final int currentAudioClips;
  final int currentWebcamClips;

  final String? error;

  const RecordingSessionState({
    this.initialized = false,
    this.active = false,
    this.paused = false,
    this.busy = false,
    this.cameraBusy = false,
    this.slideIndex = 0,
    this.slideElapsedMs = 0,
    this.sessionElapsedMs = 0,
    this.amplitude = 0,
    this.amplitudeDb = -80,
    this.micEnabled = true,
    this.cameraEnabled = false,
    this.micAvailable = false,
    this.cameraAvailable = false,
    this.microphones = const [],
    this.selectedMicrophoneId,
    this.cameras = const [],
    this.selectedCameraName,
    this.cameraController,
    this.currentAudioClips = 0,
    this.currentWebcamClips = 0,
    this.error,
  });

  bool get isRecording => active && !paused;
  bool get canPause => active && !paused;
  bool get canResume => active && paused;

  InputDevice? get selectedMicrophone {
    final id = selectedMicrophoneId;
    if (id == null) return null;
    for (final device in microphones) {
      if (device.id == id) return device;
    }
    return null;
  }

  String get microphoneLabel {
    final device = selectedMicrophone;
    if (device != null && device.label.trim().isNotEmpty) {
      return device.label.trim();
    }
    if (microphones.isNotEmpty) {
      final first = microphones.first;
      return first.label.trim().isEmpty
          ? 'Default microphone'
          : first.label.trim();
    }
    return micAvailable ? 'Default microphone' : 'No microphone found';
  }

  String get cameraLabel {
    final name = selectedCameraName;
    if (name != null && name.trim().isNotEmpty) return name.trim();
    if (cameras.isNotEmpty) {
      final first = cameras.first;
      return first.name.trim().isEmpty ? 'Camera 1' : first.name.trim();
    }
    return cameraAvailable ? 'Default camera' : 'No camera found';
  }

  RecordingSessionState copyWith({
    bool? initialized,
    bool? active,
    bool? paused,
    bool? busy,
    bool? cameraBusy,
    int? slideIndex,
    int? slideElapsedMs,
    int? sessionElapsedMs,
    double? amplitude,
    double? amplitudeDb,
    bool? micEnabled,
    bool? cameraEnabled,
    bool? micAvailable,
    bool? cameraAvailable,
    List<InputDevice>? microphones,
    String? selectedMicrophoneId,
    bool clearSelectedMicrophone = false,
    List<CameraDescription>? cameras,
    String? selectedCameraName,
    CameraController? cameraController,
    bool clearCameraController = false,
    int? currentAudioClips,
    int? currentWebcamClips,
    String? error,
    bool clearError = false,
  }) {
    return RecordingSessionState(
      initialized: initialized ?? this.initialized,
      active: active ?? this.active,
      paused: paused ?? this.paused,
      busy: busy ?? this.busy,
      cameraBusy: cameraBusy ?? this.cameraBusy,
      slideIndex: slideIndex ?? this.slideIndex,
      slideElapsedMs: slideElapsedMs ?? this.slideElapsedMs,
      sessionElapsedMs: sessionElapsedMs ?? this.sessionElapsedMs,
      amplitude: amplitude ?? this.amplitude,
      amplitudeDb: amplitudeDb ?? this.amplitudeDb,
      micEnabled: micEnabled ?? this.micEnabled,
      cameraEnabled: cameraEnabled ?? this.cameraEnabled,
      micAvailable: micAvailable ?? this.micAvailable,
      cameraAvailable: cameraAvailable ?? this.cameraAvailable,
      microphones: microphones ?? this.microphones,
      selectedMicrophoneId: clearSelectedMicrophone
          ? null
          : selectedMicrophoneId ?? this.selectedMicrophoneId,
      cameras: cameras ?? this.cameras,
      selectedCameraName: selectedCameraName ?? this.selectedCameraName,
      cameraController: clearCameraController
          ? null
          : cameraController ?? this.cameraController,
      currentAudioClips: currentAudioClips ?? this.currentAudioClips,
      currentWebcamClips: currentWebcamClips ?? this.currentWebcamClips,
      error: clearError ? null : error ?? this.error,
    );
  }
}

/// Owns the microphone and webcam while the Record workspace is open.
///
/// Each slide is captured as a sequence of short media segments. A new segment
/// starts after pause/resume, on a slide change, and when the input device is
/// switched. Keeping the segments separate avoids needing a native muxer and
/// lets us store every byte of the recording in the slide metadata.
class RecordingSessionController extends Notifier<RecordingSessionState> {
  AudioRecorder? _recorder;
  StreamSubscription<Amplitude>? _amplitudeSubscription;
  Timer? _ticker;
  Directory? _tempDirectory;

  final Stopwatch _slideWatch = Stopwatch();
  final Stopwatch _sessionWatch = Stopwatch();
  int _slideAccumulatedMs = 0;
  int _sessionAccumulatedMs = 0;

  final List<RecordedMediaClip> _audioClips = [];
  final List<RecordedMediaClip> _webcamClips = [];

  String? _audioPath;
  int _audioOffsetMs = 0;
  final Stopwatch _audioWatch = Stopwatch();
  bool _audioBusy = false;

  int _webcamOffsetMs = 0;
  final Stopwatch _webcamWatch = Stopwatch();
  bool _webcamRecording = false;
  bool _webcamBusy = false;

  bool _starting = false;
  bool _stopping = false;
  bool _switchingSlide = false;
  bool _disposed = false;

  @override
  RecordingSessionState build() {
    return const RecordingSessionState();
  }

  // ── Discovery and lifetime ─────────────────────────────────────────────────

  Future<void> initialize() async {
    if (_disposed || state.initialized || state.busy) return;
    state = state.copyWith(busy: true, clearError: true);

    if (_recorder == null) {
      try {
        _recorder = AudioRecorder();
      } catch (error) {
        _recorder = null;
        state = state.copyWith(
          error: 'The audio recorder could not be created on this device.',
        );
      }
    }

    var micAllowed = false;
    var microphones = <InputDevice>[];
    final recorder = _recorder;
    if (recorder != null) {
      try {
        micAllowed = await recorder.hasPermission(request: true);
        if (micAllowed) {
          microphones = await recorder.listInputDevices();
        }
      } catch (error) {
        micAllowed = false;
        state = state.copyWith(
          error:
              'Microphone access is unavailable. Recording will continue with '
              'slide timings only.',
        );
      }
    }

    var cameras = <CameraDescription>[];
    try {
      cameras = await availableCameras();
    } catch (_) {
      cameras = <CameraDescription>[];
    }

    final previousMic = state.selectedMicrophoneId;
    String? selectedMic;
    if (microphones.isNotEmpty) {
      selectedMic = microphones.any((device) => device.id == previousMic)
          ? previousMic
          : microphones.first.id;
    }

    final previousCamera = state.selectedCameraName;
    String? selectedCamera;
    if (cameras.isNotEmpty) {
      selectedCamera = cameras.any((camera) => camera.name == previousCamera)
          ? previousCamera
          : cameras.first.name;
    }

    if (!micAllowed && state.error == null && recorder != null) {
      state = state.copyWith(
        error:
            'Microphone permission was not granted. Recording will continue '
            'with slide timings only.',
      );
    }

    final micReady = micAllowed && microphones.isNotEmpty;
    state = state.copyWith(
      initialized: true,
      busy: false,
      micEnabled: micReady ? state.micEnabled : false,
      micAvailable: micReady,
      cameraEnabled: cameras.isEmpty ? false : state.cameraEnabled,
      cameraAvailable: cameras.isNotEmpty,
      microphones: microphones,
      selectedMicrophoneId: selectedMic,
      clearSelectedMicrophone: selectedMic == null,
      cameras: cameras,
      selectedCameraName: selectedCamera,
    );
  }

  /// Prepares the workspace for [slideIndex] without beginning a capture.
  Future<void> prepare({required int slideIndex}) async {
    if (_disposed) return;
    if (!state.initialized) await initialize();
    if (_disposed || state.active) return;
    final slides = ref.read(presentationControllerProvider).slides;
    if (slides.isEmpty) return;
    final index = slideIndex.clamp(0, slides.length - 1);
    state = state.copyWith(
      slideIndex: index,
      slideElapsedMs: 0,
      sessionElapsedMs: 0,
      currentAudioClips: 0,
      currentWebcamClips: 0,
      amplitude: 0,
      amplitudeDb: -80,
    );
    if (state.cameraEnabled &&
        state.cameraAvailable &&
        state.cameraController == null) {
      await _ensureCamera();
    }
  }

  /// Starts a capture pass at the current slide. The session begins at the
  /// first slide when [fromBeginning] is true.
  Future<void> start({bool fromBeginning = false}) async {
    if (_disposed || state.active || _starting) return;
    _starting = true;
    try {
      if (!state.initialized) await initialize();
      if (_disposed || !state.initialized || state.active) return;

      final slides = ref.read(presentationControllerProvider).slides;
      if (slides.isEmpty) {
        state = state.copyWith(
          error: 'Add at least one slide before recording.',
        );
        return;
      }

      final index = fromBeginning
          ? 0
          : state.slideIndex.clamp(0, slides.length - 1);

      _resetSlideBuffers();
      _slideAccumulatedMs = 0;
      _sessionAccumulatedMs = 0;
      _slideWatch
        ..reset()
        ..start();
      _sessionWatch
        ..reset()
        ..start();

      state = state.copyWith(
        active: true,
        paused: false,
        slideIndex: index,
        slideElapsedMs: 0,
        sessionElapsedMs: 0,
        amplitude: 0,
        amplitudeDb: -80,
        currentAudioClips: 0,
        currentWebcamClips: 0,
        clearError: true,
      );

      _startTicker();
      await _startAmplitudeUpdates();

      if (state.cameraEnabled && state.cameraController == null) {
        await _ensureCamera();
      }

      await _startAudioClip();
      await _startWebcamClip();
      _publishClipCounts();
    } finally {
      _starting = false;
    }
  }

  Future<void> pause() async {
    if (_disposed || !state.active || state.paused) return;
    final audio = await _stopAudioClip();
    final webcam = await _stopWebcamClip();
    if (audio != null) _audioClips.add(audio);
    if (webcam != null) _webcamClips.add(webcam);

    _slideAccumulatedMs += _slideWatch.elapsedMilliseconds;
    _slideWatch.stop();
    _sessionAccumulatedMs += _sessionWatch.elapsedMilliseconds;
    _sessionWatch.stop();
    _ticker?.cancel();
    _ticker = null;

    state = state.copyWith(
      paused: true,
      slideElapsedMs: _slideAccumulatedMs,
      sessionElapsedMs: _sessionAccumulatedMs,
      amplitude: 0,
      amplitudeDb: -80,
      currentAudioClips: _audioClips.length,
      currentWebcamClips: _webcamClips.length,
    );
  }

  Future<void> resume() async {
    if (_disposed || !state.active || !state.paused) return;
    _slideWatch
      ..reset()
      ..start();
    _sessionWatch
      ..reset()
      ..start();

    state = state.copyWith(paused: false);
    _startTicker();
    await _startAmplitudeUpdates();
    await _startAudioClip();
    await _startWebcamClip();
  }

  Future<void> stop() async {
    if (_disposed || !state.active || _stopping) return;
    _stopping = true;
    try {
      final audio = await _stopAudioClip();
      final webcam = await _stopWebcamClip();
      if (audio != null) _audioClips.add(audio);
      if (webcam != null) _webcamClips.add(webcam);

      if (_slideWatch.isRunning) {
        _slideAccumulatedMs += _slideWatch.elapsedMilliseconds;
      }
      _slideWatch.stop();
      if (_sessionWatch.isRunning) {
        _sessionAccumulatedMs += _sessionWatch.elapsedMilliseconds;
      }
      _sessionWatch.stop();

      _commitCurrentSlide();
      final recordedMs = _slideDurationMs();
      final totalMs = _sessionAccumulatedMs;

      _ticker?.cancel();
      _ticker = null;
      await _stopAmplitudeUpdates();

      state = state.copyWith(
        active: false,
        paused: false,
        slideElapsedMs: recordedMs,
        sessionElapsedMs: totalMs,
        amplitude: 0,
        amplitudeDb: -80,
        currentAudioClips: _audioClips.length,
        currentWebcamClips: _webcamClips.length,
      );

      _resetSlideBuffers();
      _slideAccumulatedMs = 0;
      _sessionAccumulatedMs = 0;
      _slideWatch.reset();
      _sessionWatch.reset();
    } finally {
      _stopping = false;
    }
  }

  /// Releases every platform resource while preserving the user's device
  /// preferences so the next recording pass starts with the same setup.
  Future<void> disposeSession() async {
    if (_disposed) return;
    if (state.active) {
      await stop();
    }
    _disposed = true;
    final micEnabled = state.micEnabled;
    final cameraEnabled = state.cameraEnabled;
    final microphoneId = state.selectedMicrophoneId;
    final cameraName = state.selectedCameraName;
    _ticker?.cancel();
    _ticker = null;
    await _stopAmplitudeUpdates();
    try {
      await _stopAudioClip();
    } catch (_) {}
    try {
      await _stopWebcamClip();
    } catch (_) {}
    await _disposeCamera();
    _slideWatch.stop();
    _sessionWatch.stop();
    _slideAccumulatedMs = 0;
    _sessionAccumulatedMs = 0;
    _resetSlideBuffers();
    try {
      await _recorder?.dispose();
    } catch (_) {}
    _recorder = null;
    final temp = _tempDirectory;
    _tempDirectory = null;
    if (temp != null) {
      try {
        if (await temp.exists()) {
          await temp.delete(recursive: true);
        }
      } catch (_) {}
    }
    state = RecordingSessionState(
      micEnabled: micEnabled,
      cameraEnabled: cameraEnabled,
      selectedMicrophoneId: microphoneId,
      selectedCameraName: cameraName,
    );
    // The controller is shared by the ribbon and the studio, so a closed
    // session must remain reusable for the next recording pass.
    _disposed = false;
  }

  // ── Slide navigation ───────────────────────────────────────────────────────

  Future<void> nextSlide() async {
    final slides = ref.read(presentationControllerProvider).slides;
    if (state.slideIndex + 1 >= slides.length) return;
    await goToSlide(state.slideIndex + 1);
  }

  Future<void> previousSlide() async {
    if (state.slideIndex <= 0) return;
    await goToSlide(state.slideIndex - 1);
  }

  Future<void> goToSlide(int index) async {
    if (_disposed || _switchingSlide) return;
    final slides = ref.read(presentationControllerProvider).slides;
    if (index < 0 || index >= slides.length || index == state.slideIndex) {
      return;
    }
    if (!state.active) {
      state = state.copyWith(
        slideIndex: index,
        slideElapsedMs: 0,
        currentAudioClips: 0,
        currentWebcamClips: 0,
        amplitude: 0,
        amplitudeDb: -80,
      );
      return;
    }

    _switchingSlide = true;
    try {
      final audio = await _stopAudioClip();
      final webcam = await _stopWebcamClip();
      if (audio != null) _audioClips.add(audio);
      if (webcam != null) _webcamClips.add(webcam);
      if (_slideWatch.isRunning) {
        _slideAccumulatedMs += _slideWatch.elapsedMilliseconds;
      }
      _slideWatch.stop();

      _commitCurrentSlide();
      _resetSlideBuffers();
      _slideAccumulatedMs = 0;
      _slideWatch.reset();
      if (!state.paused) _slideWatch.start();

      state = state.copyWith(
        slideIndex: index,
        slideElapsedMs: 0,
        currentAudioClips: 0,
        currentWebcamClips: 0,
        amplitude: 0,
        amplitudeDb: -80,
      );

      if (!state.paused) {
        await _startAudioClip();
        await _startWebcamClip();
      }
      _publishClipCounts();
    } finally {
      _switchingSlide = false;
    }
  }

  // ── Device controls ────────────────────────────────────────────────────────

  Future<void> setMicEnabled(bool enabled) async {
    if (_disposed || state.micEnabled == enabled) return;
    if (enabled) {
      if (!state.micAvailable) {
        state = state.copyWith(
          error:
              'No microphone is available. Connect a microphone or check '
              'Windows privacy settings.',
        );
        return;
      }
      state = state.copyWith(micEnabled: true, clearError: true);
      if (state.active && !state.paused) await _startAudioClip();
    } else {
      if (state.active && !state.paused) {
        final clip = await _stopAudioClip();
        if (clip != null) _audioClips.add(clip);
      }
      state = state.copyWith(
        micEnabled: false,
        amplitude: 0,
        amplitudeDb: -80,
        currentAudioClips: _audioClips.length,
      );
    }
  }

  Future<void> setCameraEnabled(bool enabled) async {
    if (_disposed || state.cameraBusy || state.cameraEnabled == enabled) return;
    if (!enabled) {
      state = state.copyWith(cameraBusy: true);
      try {
        if (state.active && !state.paused) {
          final clip = await _stopWebcamClip();
          if (clip != null) _webcamClips.add(clip);
        }
        await _disposeCamera();
        state = state.copyWith(
          cameraEnabled: false,
          cameraController: null,
          clearCameraController: true,
          cameraBusy: false,
          currentWebcamClips: _webcamClips.length,
        );
      } finally {
        state = state.copyWith(cameraBusy: false);
      }
      return;
    }

    if (!state.cameraAvailable || state.cameras.isEmpty) {
      state = state.copyWith(
        error:
            'No camera was found. Connect a webcam or check Windows privacy '
            'settings.',
      );
      return;
    }

    state = state.copyWith(cameraBusy: true, cameraEnabled: true);
    final opened = await _ensureCamera();
    state = state.copyWith(cameraBusy: false);
    if (!opened) {
      state = state.copyWith(cameraEnabled: false);
      return;
    }
    if (state.active && !state.paused) await _startWebcamClip();
    _publishClipCounts();
  }

  Future<void> selectMicrophone(String? id) async {
    if (_disposed || id == state.selectedMicrophoneId) return;
    final wasRecording = state.active && !state.paused && state.micEnabled;
    if (wasRecording) {
      final clip = await _stopAudioClip();
      if (clip != null) _audioClips.add(clip);
    }
    state = state.copyWith(
      selectedMicrophoneId: id,
      clearSelectedMicrophone: id == null,
      currentAudioClips: _audioClips.length,
    );
    if (wasRecording) await _startAudioClip();
  }

  Future<void> selectCamera(String name) async {
    if (_disposed || state.cameraBusy || name == state.selectedCameraName) {
      return;
    }
    final description = state.cameras
        .where((camera) => camera.name == name)
        .toList();
    if (description.isEmpty) return;

    final wasRecording = state.active && !state.paused && state.cameraEnabled;
    state = state.copyWith(cameraBusy: true);
    try {
      if (wasRecording) {
        final clip = await _stopWebcamClip();
        if (clip != null) _webcamClips.add(clip);
      }
      await _disposeCamera();
      state = state.copyWith(
        selectedCameraName: name,
        cameraController: null,
        clearCameraController: true,
        cameraEnabled: true,
        currentWebcamClips: _webcamClips.length,
      );
      final opened = await _ensureCamera();
      if (!opened) {
        state = state.copyWith(cameraEnabled: false);
        return;
      }
      if (wasRecording) await _startWebcamClip();
    } finally {
      state = state.copyWith(cameraBusy: false);
    }
  }

  Future<void> refreshDevices() async {
    if (_disposed || state.active || state.busy) return;
    await _disposeCamera();
    state = state.copyWith(
      initialized: false,
      cameraEnabled: false,
      cameraController: null,
      clearCameraController: true,
    );
    await initialize();
  }

  /// Sets the ribbon camera preference without opening the device. The Record
  /// Studio opens the camera when it prepares or starts a recording.
  void setCameraPreference(bool enabled) {
    if (_disposed) return;
    if (enabled && (!state.cameraAvailable || state.cameras.isEmpty)) {
      state = state.copyWith(
        cameraEnabled: false,
        error:
            'No camera was found. Connect a webcam or check Windows privacy '
            'settings.',
      );
      return;
    }
    if (!enabled) {
      if (state.cameraController != null) {
        unawaited(setCameraEnabled(false));
      } else {
        state = state.copyWith(cameraEnabled: false, clearError: true);
      }
      return;
    }
    state = state.copyWith(cameraEnabled: true, clearError: true);
  }

  /// Selects the preferred camera; switches a live preview when one is open.
  void selectCameraPreference(String name) {
    if (_disposed) return;
    final available = state.cameras.any((camera) => camera.name == name);
    if (!available) return;
    if (state.cameraController != null && state.selectedCameraName != name) {
      unawaited(selectCamera(name));
      return;
    }
    state = state.copyWith(
      selectedCameraName: name,
      cameraEnabled: true,
      clearError: true,
    );
  }

  void clearError() {
    if (state.error != null) state = state.copyWith(clearError: true);
  }

  // ── Audio capture ──────────────────────────────────────────────────────────

  Future<void> _startAudioClip() async {
    if (_disposed ||
        !state.active ||
        state.paused ||
        !state.micEnabled ||
        !state.micAvailable ||
        _audioBusy) {
      return;
    }
    final recorder = _recorder;
    if (recorder == null || _audioPath != null) return;
    _audioBusy = true;
    try {
      final path = await _clipPath('audio', 'm4a');
      _audioOffsetMs = _currentSlideElapsed();
      final config = RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 44100,
        numChannels: 1,
        device: state.selectedMicrophone,
        autoGain: true,
      );
      await recorder.start(config, path: path);
      _audioPath = path;
      _audioWatch
        ..reset()
        ..start();
    } catch (error) {
      _audioPath = null;
      _audioWatch.stop();
      state = state.copyWith(
        error:
            'Microphone capture failed. ${_describeError(error)} '
            'Slide timings are still being recorded.',
      );
    } finally {
      _audioBusy = false;
    }
  }

  Future<RecordedMediaClip?> _stopAudioClip() async {
    final recorder = _recorder;
    final path = _audioPath;
    final duration = _audioWatch.elapsedMilliseconds;
    _audioWatch.stop();
    _audioPath = null;
    if (recorder == null || path == null) return null;
    try {
      final stoppedPath = await recorder.stop();
      final file = File(stoppedPath ?? path);
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      _deleteQuietly(file);
      if (bytes.isEmpty) return null;
      return RecordedMediaClip(
        bytes: bytes,
        extension: 'm4a',
        durationMs: math.max(0, duration),
        offsetMs: _audioOffsetMs,
      );
    } catch (_) {
      _deleteQuietly(File(path));
      return null;
    }
  }

  Future<void> _startAmplitudeUpdates() async {
    await _stopAmplitudeUpdates();
    final recorder = _recorder;
    if (recorder == null) return;
    _amplitudeSubscription = recorder
        .onAmplitudeChanged(const Duration(milliseconds: 100))
        .listen(
          (amplitude) {
            if (_disposed ||
                !state.active ||
                state.paused ||
                !state.micEnabled) {
              return;
            }
            final db = amplitude.current.isFinite
                ? amplitude.current.clamp(-80.0, 0.0).toDouble()
                : -80.0;
            final normalised = ((db + 60) / 60).clamp(0.0, 1.0).toDouble();
            state = state.copyWith(amplitude: normalised, amplitudeDb: db);
          },
          onError: (_) {},
          cancelOnError: false,
        );
  }

  Future<void> _stopAmplitudeUpdates() async {
    await _amplitudeSubscription?.cancel();
    _amplitudeSubscription = null;
    if (state.active) {
      state = state.copyWith(amplitude: 0, amplitudeDb: -80);
    }
  }

  // ── Webcam capture ─────────────────────────────────────────────────────────

  Future<bool> _ensureCamera() async {
    final current = state.cameraController;
    final selectedName = state.selectedCameraName;
    if (current != null &&
        current.value.isInitialized &&
        selectedName != null &&
        current.description.name == selectedName) {
      return true;
    }
    await _disposeCamera();
    CameraDescription? description;
    for (final camera in state.cameras) {
      if (camera.name == selectedName) {
        description = camera;
        break;
      }
    }
    description ??= state.cameras.isNotEmpty ? state.cameras.first : null;
    if (description == null) return false;

    final controller = CameraController(
      description,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    try {
      await controller.initialize().timeout(const Duration(seconds: 20));
    } catch (error) {
      try {
        await controller.dispose();
      } catch (_) {}
      state = state.copyWith(
        error:
            'The camera could not be started. ${_describeError(error)} '
            'You can still record narration and slide timings.',
      );
      return false;
    }
    if (_disposed) {
      try {
        await controller.dispose();
      } catch (_) {}
      return false;
    }
    state = state.copyWith(
      cameraController: controller,
      selectedCameraName: description.name,
    );
    return true;
  }

  Future<void> _disposeCamera() async {
    final controller = state.cameraController;
    if (controller == null) return;
    state = state.copyWith(cameraController: null, clearCameraController: true);
    try {
      if (controller.value.isRecordingVideo) {
        try {
          await controller.stopVideoRecording();
        } catch (_) {}
      }
      await controller.dispose();
    } catch (_) {}
  }

  Future<void> _startWebcamClip() async {
    if (_disposed ||
        !state.active ||
        state.paused ||
        !state.cameraEnabled ||
        _webcamBusy ||
        _webcamRecording) {
      return;
    }
    final controller = state.cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    _webcamBusy = true;
    try {
      _webcamOffsetMs = _currentSlideElapsed();
      await controller.startVideoRecording();
      _webcamRecording = true;
      _webcamWatch
        ..reset()
        ..start();
    } catch (error) {
      _webcamRecording = false;
      _webcamWatch.stop();
      state = state.copyWith(
        error:
            'Webcam recording could not start. ${_describeError(error)} '
            'Narration and slide timings continue.',
      );
    } finally {
      _webcamBusy = false;
    }
  }

  Future<RecordedMediaClip?> _stopWebcamClip() async {
    final controller = state.cameraController;
    final duration = _webcamWatch.elapsedMilliseconds;
    _webcamWatch.stop();
    if (controller == null || !_webcamRecording) return null;
    _webcamRecording = false;
    try {
      final file = await controller.stopVideoRecording();
      final path = file.path;
      if (path.isEmpty) return null;
      final source = File(path);
      if (!await source.exists()) return null;
      final bytes = await source.readAsBytes();
      _deleteQuietly(source);
      if (bytes.isEmpty) return null;
      final extension = _extensionOf(path, fallback: 'mp4');
      return RecordedMediaClip(
        bytes: bytes,
        extension: extension,
        durationMs: math.max(0, duration),
        offsetMs: _webcamOffsetMs,
      );
    } catch (_) {
      return null;
    }
  }

  // ── Persistence helpers ────────────────────────────────────────────────────

  int _currentSlideElapsed() {
    return _slideAccumulatedMs +
        (_slideWatch.isRunning ? _slideWatch.elapsedMilliseconds : 0);
  }

  int _slideDurationMs() {
    var duration = _currentSlideElapsed();
    for (final clip in _audioClips) {
      duration = math.max(duration, clip.offsetMs + clip.durationMs);
    }
    for (final clip in _webcamClips) {
      duration = math.max(duration, clip.offsetMs + clip.durationMs);
    }
    return duration;
  }

  void _commitCurrentSlide() {
    final slides = ref.read(presentationControllerProvider).slides;
    if (state.slideIndex < 0 || state.slideIndex >= slides.length) return;
    final duration = _slideDurationMs();
    final hasMedia = _audioClips.isNotEmpty || _webcamClips.isNotEmpty;
    if (!hasMedia && duration < 250) return;

    final notifier = ref.read(presentationControllerProvider.notifier);
    if (hasMedia) {
      notifier.saveSlideRecording(
        state.slideIndex,
        SlideRecording(
          audioClips: List<RecordedMediaClip>.unmodifiable(_audioClips),
          webcamClips: List<RecordedMediaClip>.unmodifiable(_webcamClips),
          durationMs: duration,
          recordedAt: DateTime.now(),
        ),
      );
    } else {
      notifier.saveSlideTiming(state.slideIndex, duration);
    }
  }

  void _publishClipCounts() {
    if (_disposed) return;
    state = state.copyWith(
      currentAudioClips: _audioClips.length,
      currentWebcamClips: _webcamClips.length,
    );
  }

  void _resetSlideBuffers() {
    _audioClips.clear();
    _webcamClips.clear();
    _audioOffsetMs = 0;
    _webcamOffsetMs = 0;
    _audioWatch.reset();
    _webcamWatch.reset();
    _webcamRecording = false;
    _audioPath = null;
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (_disposed || !state.active || state.paused) return;
      final slideMs = _currentSlideElapsed();
      final sessionMs =
          _sessionAccumulatedMs +
          (_sessionWatch.isRunning ? _sessionWatch.elapsedMilliseconds : 0);
      state = state.copyWith(
        slideElapsedMs: slideMs,
        sessionElapsedMs: sessionMs,
      );
    });
  }

  Future<String> _clipPath(String prefix, String extension) async {
    final directory = await _ensureTempDirectory();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return '${directory.path}${Platform.pathSeparator}'
        '${prefix}_${state.slideIndex}_$stamp.$extension';
  }

  Future<Directory> _ensureTempDirectory() async {
    final existing = _tempDirectory;
    if (existing != null && await existing.exists()) return existing;
    final base = await getTemporaryDirectory();
    final directory = Directory(
      '${base.path}${Platform.pathSeparator}ispc_recordings',
    );
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    _tempDirectory = directory;
    return directory;
  }

  String _extensionOf(String path, {required String fallback}) {
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return fallback;
    final extension = path
        .substring(dot + 1)
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
        .toLowerCase();
    return extension.isEmpty ? fallback : extension;
  }

  void _deleteQuietly(File file) {
    try {
      if (file.existsSync()) file.deleteSync();
    } catch (_) {}
  }

  String _describeError(Object error) {
    final text = error.toString();
    if (text.startsWith('Exception: ')) {
      return text.substring('Exception: '.length);
    }
    if (text.startsWith('PlatformException(')) {
      return 'The device reported a capture error.';
    }
    if (text.length > 180) return '${text.substring(0, 180)}…';
    return text;
  }
}

final recordingSessionProvider =
    NotifierProvider<RecordingSessionController, RecordingSessionState>(
      RecordingSessionController.new,
    );
