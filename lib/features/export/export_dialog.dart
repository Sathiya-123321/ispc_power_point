// ignore_for_file: avoid_print
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/models/presentation.dart';
import '../../services/export/handout_builder.dart';
import '../../services/export/image_exporter.dart';
import '../../services/export/pdf_exporter.dart';
import '../../services/pptx/pptx_writer.dart';
import '../../state/presentation_controller.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Brand colours
// ─────────────────────────────────────────────────────────────────────────────
const _kOrange = Color(0xFFD24726);
const _kSelectedBg = Color(0xFFFFE8A8);
const _kSidebarBg = Color(0xFFF8F8F8);
const _kBorder = Color(0xFFE5E5E5);

// ─────────────────────────────────────────────────────────────────────────────
// Export format enum
// ─────────────────────────────────────────────────────────────────────────────
enum _ExportFormat { pptx, pdf, png, jpeg, video, gif }

extension _ExportFormatX on _ExportFormat {
  String get label {
    switch (this) {
      case _ExportFormat.pptx:
        return 'PowerPoint (.pptx)';
      case _ExportFormat.pdf:
        return 'PDF Document';
      case _ExportFormat.png:
        return 'PNG Images (per slide)';
      case _ExportFormat.jpeg:
        return 'JPEG Images (per slide)';
      case _ExportFormat.video:
        return 'Video (MP4)';
      case _ExportFormat.gif:
        return 'GIF Animation';
    }
  }

  IconData get icon {
    switch (this) {
      case _ExportFormat.pptx:
        return Icons.slideshow;
      case _ExportFormat.pdf:
        return Icons.picture_as_pdf;
      case _ExportFormat.png:
        return Icons.image;
      case _ExportFormat.jpeg:
        return Icons.photo;
      case _ExportFormat.video:
        return Icons.videocam;
      case _ExportFormat.gif:
        return Icons.gif;
    }
  }

  bool get isDisabled =>
      this == _ExportFormat.video || this == _ExportFormat.gif;
}

// ─────────────────────────────────────────────────────────────────────────────
// Slide range enum
// ─────────────────────────────────────────────────────────────────────────────
enum _SlideRange { all, current, custom }

// ─────────────────────────────────────────────────────────────────────────────
// Export Dialog
// ─────────────────────────────────────────────────────────────────────────────

/// Opens the export dialog. Call via:
/// ```dart
/// showDialog(context: context, builder: (_) => const ExportDialog());
/// ```
class ExportDialog extends ConsumerStatefulWidget {
  const ExportDialog({super.key});

  @override
  ConsumerState<ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends ConsumerState<ExportDialog> {
  // ── sidebar selection ──────────────────────────────────────────────────────
  _ExportFormat _format = _ExportFormat.pptx;

  // ── shared destination ────────────────────────────────────────────────────
  String _destPath = '';

  // ── PPTX options ──────────────────────────────────────────────────────────
  final _pptxFilenameCtrl = TextEditingController(text: 'Presentation1');
  bool _pptxIncludeNotes = false;
  bool _pptxPasswordEnabled = false;
  final _pptxPasswordCtrl = TextEditingController();
  bool _pptxPasswordVisible = false;
  String _pptxCompatibility = 'PowerPoint 2019+';

  // ── PDF options ───────────────────────────────────────────────────────────
  final _pdfFilenameCtrl = TextEditingController(text: 'Presentation1');
  String _pdfQuality = 'High (print)';
  _SlideRange _pdfSlideRange = _SlideRange.all;
  final _pdfCustomRangeCtrl = TextEditingController(text: '1-3');
  bool _pdfIncludeNotes = false;
  bool _pdfIncludeSlideNumbers = true;
  HandoutLayout _pdfHandoutLayout = HandoutLayout.threePerPage;

  // ── Image (PNG/JPEG) options ───────────────────────────────────────────────
  String _imgFolderPath = '';
  String _imgScale = '2x';
  double _jpegQuality = 85;

  // ── progress / done state ─────────────────────────────────────────────────
  bool _exporting = false;
  double _progress = 0;
  String? _doneMessage;
  String? _donePath;

  @override
  void initState() {
    super.initState();
    _initDestPath();
  }

  Future<void> _initDestPath() async {
    final docs = await getApplicationDocumentsDirectory();
    if (!mounted) return;
    setState(() {
      _destPath = docs.path;
      _imgFolderPath = docs.path;
    });
  }

  @override
  void dispose() {
    _pptxFilenameCtrl.dispose();
    _pptxPasswordCtrl.dispose();
    _pdfFilenameCtrl.dispose();
    _pdfCustomRangeCtrl.dispose();
    super.dispose();
  }

  // ── helpers ────────────────────────────────────────────────────────────────

  Future<void> _pickDestinationFile({required String extension}) async {
    final result = await FilePicker.platform.saveFile(
      dialogTitle: 'Export as $extension',
      fileName: '${_pptxFilenameCtrl.text}.$extension',
      type: FileType.any,
    );
    if (result != null && mounted) {
      setState(() => _destPath = result);
    }
  }

  Future<void> _pickDestinationFolder() async {
    final result = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Select export folder',
    );
    if (result != null && mounted) {
      setState(() {
        _imgFolderPath = result;
        _destPath = result;
      });
    }
  }

  double _scaleValue() {
    switch (_imgScale) {
      case '1x':
        return 1.0;
      case '3x':
        return 3.0;
      default:
        return 2.0;
    }
  }

  Future<void> _doExport(Presentation presentation) async {
    setState(() {
      _exporting = true;
      _progress = 0;
      _doneMessage = null;
      _donePath = null;
    });

    try {
      switch (_format) {
        case _ExportFormat.pptx:
          await _exportPptx(presentation);
          break;
        case _ExportFormat.pdf:
          await _exportPdf(presentation);
          break;
        case _ExportFormat.png:
          await _exportImages(presentation, ImageExportFormat.png);
          break;
        case _ExportFormat.jpeg:
          await _exportImages(presentation, ImageExportFormat.jpg);
          break;
        case _ExportFormat.video:
        case _ExportFormat.gif:
          // disabled – should never reach here
          break;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e', style: const TextStyle(fontFamily: 'Segoe UI')),
            backgroundColor: Colors.red[700],
          ),
        );
        setState(() => _exporting = false);
      }
    }
  }

  Future<void> _exportPptx(Presentation presentation) async {
    setState(() => _progress = 0.1);
    final bytes = await PptxWriter().generatePptxBytes(presentation);
    setState(() => _progress = 0.8);

    // Determine save path
    String savePath;
    if (_destPath.endsWith('.pptx')) {
      savePath = _destPath;
    } else {
      savePath = '$_destPath${Platform.pathSeparator}${_pptxFilenameCtrl.text.trim()}.pptx';
    }

    await File(savePath).writeAsBytes(bytes);
    setState(() => _progress = 1.0);
    _markDone('Saved PPTX', savePath, isFolder: false);
  }

  Future<void> _exportPdf(Presentation presentation) async {
    setState(() => _progress = 0.1);

    final bool useHandout = _pdfHandoutLayout != HandoutLayout.onePerPage &&
        _pdfIncludeNotes == false;

    String savePath;
    if (_destPath.endsWith('.pdf')) {
      savePath = _destPath;
    } else {
      savePath = '$_destPath${Platform.pathSeparator}${_pdfFilenameCtrl.text.trim()}.pdf';
    }

    if (useHandout) {
      setState(() => _progress = 0.3);
      final bytes = await HandoutBuilder().buildHandout(
        presentation,
        layout: _pdfHandoutLayout,
        includeNoteLines: _pdfIncludeNotes,
        includePageNumbers: _pdfIncludeSlideNumbers,
      );
      setState(() => _progress = 0.85);
      await File(savePath).writeAsBytes(bytes);
    } else {
      setState(() => _progress = 0.3);
      final exporter = PdfExporter();
      final bytes = await exporter.exportToPdf(
        presentation,
        includeNotes: _pdfIncludeNotes,
        includeSlideNumbers: _pdfIncludeSlideNumbers,
      );
      setState(() => _progress = 0.85);
      await File(savePath).writeAsBytes(bytes);
    }

    setState(() => _progress = 1.0);
    _markDone('Saved PDF', savePath, isFolder: false);
  }

  Future<void> _exportImages(Presentation presentation, ImageExportFormat fmt) async {
    final exporter = ImageExporter();
    final total = presentation.slides.length;
    final ext = fmt == ImageExportFormat.png ? 'png' : 'jpg';
    final folder = Directory(_imgFolderPath);
    if (!folder.existsSync()) folder.createSync(recursive: true);

    for (int i = 0; i < total; i++) {
      setState(() => _progress = (i + 1) / total);
      final bytes = await exporter.exportSlide(
        presentation.slides[i],
        format: fmt,
        scale: _scaleValue(),
        jpegQuality: _jpegQuality.round(),
      );
      final path =
          '${_imgFolderPath}${Platform.pathSeparator}Slide_${(i + 1).toString().padLeft(2, '0')}.$ext';
      await File(path).writeAsBytes(bytes);
    }

    _markDone('Images saved ($total slides)', _imgFolderPath, isFolder: true);
  }

  void _markDone(String msg, String path, {required bool isFolder}) {
    if (!mounted) return;
    setState(() {
      _exporting = false;
      _doneMessage = msg;
      _donePath = path;
    });
  }

  Future<void> _openFolder(String path) async {
    final uri = Uri.file(Directory(path).parent.path);
    if (!await launchUrl(uri)) {
      print('Could not open folder: $uri');
    }
  }

  // ── build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final presentation = ref.read(presentationControllerProvider);

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 900,
        height: 600,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _kBorder),
          boxShadow: const [
            BoxShadow(
              color: Color(0x28000000),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: Row(
                  children: [
                    _buildSidebar(),
                    Expanded(child: _buildRightPanel(presentation)),
                  ],
                ),
              ),
              _buildProgressBar(),
              _buildBottomBar(context, presentation),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────

  Widget _buildHeader(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _kBorder)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFFDF2F2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFFCDD2)),
            ),
            child: const Icon(Icons.download, color: _kOrange, size: 20),
          ),
          const SizedBox(width: 12),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Export Presentation',
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDF2F2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFFFCDD2)),
                    ),
                    child: const Text(
                      'PACKAGE ENGINE',
                      style: TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: _kOrange,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
              const Text(
                'Choose file format, rendering quality, and handout layout preferences',
                style: TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 11,
                  color: Color(0xFF666666),
                ),
              ),
            ],
          ),
          const Spacer(),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, size: 18),
            style: IconButton.styleFrom(
              foregroundColor: const Color(0xFF666666),
              hoverColor: const Color(0xFFF5F5F5),
            ),
          ),
        ],
      ),
    );
  }

  // ── Sidebar ────────────────────────────────────────────────────────────────

  Widget _buildSidebar() {
    return Container(
      width: 220,
      color: _kSidebarBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Text(
              'FILE FORMAT',
              style: TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Color(0xFF999999),
                letterSpacing: 0.8,
              ),
            ),
          ),
          ..._ExportFormat.values.map(_buildFormatRow),
        ],
      ),
    );
  }

  Widget _buildFormatRow(_ExportFormat fmt) {
    final selected = _format == fmt;
    final disabled = fmt.isDisabled;

    return GestureDetector(
      onTap: disabled ? null : () => setState(() => _format = fmt),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? _kSelectedBg : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: selected
              ? const Border(left: BorderSide(color: _kOrange, width: 3))
              : null,
        ),
        child: Row(
          children: [
            Icon(
              fmt.icon,
              size: 18,
              color: disabled
                  ? const Color(0xFFBBBBBB)
                  : selected
                      ? _kOrange
                      : const Color(0xFF444444),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fmt.label,
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: disabled
                          ? const Color(0xFFBBBBBB)
                          : selected
                              ? const Color(0xFF1A1A1A)
                              : const Color(0xFF333333),
                    ),
                  ),
                  if (disabled)
                    const Text(
                      'Coming soon',
                      style: TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 9,
                        color: Color(0xFFBBBBBB),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Right Panel ────────────────────────────────────────────────────────────

  Widget _buildRightPanel(Presentation presentation) {
    if (_doneMessage != null) return _buildDonePanel();

    switch (_format) {
      case _ExportFormat.pptx:
        return _buildPptxPanel();
      case _ExportFormat.pdf:
        return _buildPdfPanel();
      case _ExportFormat.png:
      case _ExportFormat.jpeg:
        return _buildImagePanel();
      case _ExportFormat.video:
      case _ExportFormat.gif:
        return _buildDisabledPanel();
    }
  }

  // ── Done panel ─────────────────────────────────────────────────────────────

  Widget _buildDonePanel() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF86EFAC), width: 2),
              ),
              child: const Icon(Icons.check_rounded, color: Color(0xFF16A34A), size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              _doneMessage ?? 'Export complete',
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Saved to: ${_donePath ?? ''}',
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 11,
                color: Color(0xFF666666),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _openFolder(_donePath ?? _destPath),
              icon: const Icon(Icons.folder_open, size: 16),
              label: const Text(
                'Open Folder',
                style: TextStyle(fontFamily: 'Segoe UI'),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kOrange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => setState(() {
                _doneMessage = null;
                _donePath = null;
              }),
              child: const Text(
                'Export another format',
                style: TextStyle(fontFamily: 'Segoe UI', color: _kOrange),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── PPTX Panel ─────────────────────────────────────────────────────────────

  Widget _buildPptxPanel() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _panelHeader('Export as PowerPoint', Icons.slideshow),
          const SizedBox(height: 20),

          _fieldLabel('Filename'),
          _textField(_pptxFilenameCtrl, suffix: '.pptx'),
          const SizedBox(height: 16),

          _checkboxRow(
            label: 'Include speaker notes',
            value: _pptxIncludeNotes,
            onChanged: (v) => setState(() => _pptxIncludeNotes = v ?? false),
          ),
          const SizedBox(height: 12),

          // Password protect switch
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F8F8),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: _kBorder),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.lock_outline, size: 18, color: Color(0xFF555555)),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Password protect',
                            style: TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Require a password to open this file',
                            style: TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 10,
                              color: Color(0xFF888888),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _pptxPasswordEnabled,
                      onChanged: (v) => setState(() => _pptxPasswordEnabled = v),
                      activeColor: _kOrange,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ],
                ),
                if (_pptxPasswordEnabled) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _pptxPasswordCtrl,
                    obscureText: !_pptxPasswordVisible,
                    style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Enter password',
                      hintStyle: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5),
                        borderSide: const BorderSide(color: _kBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5),
                        borderSide: const BorderSide(color: _kOrange),
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _pptxPasswordVisible ? Icons.visibility_off : Icons.visibility,
                          size: 16,
                        ),
                        onPressed: () =>
                            setState(() => _pptxPasswordVisible = !_pptxPasswordVisible),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          _fieldLabel('Compatibility'),
          _dropdownField<String>(
            value: _pptxCompatibility,
            items: const ['PowerPoint 2019+', 'PowerPoint 2016+', 'PowerPoint 2013+'],
            onChanged: (v) => setState(() => _pptxCompatibility = v ?? _pptxCompatibility),
          ),
          const SizedBox(height: 24),

          _exportButton('Export', Icons.download),
        ],
      ),
    );
  }

  // ── PDF Panel ──────────────────────────────────────────────────────────────

  Widget _buildPdfPanel() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _panelHeader('Export as PDF Document', Icons.picture_as_pdf),
          const SizedBox(height: 20),

          _fieldLabel('Filename'),
          _textField(_pdfFilenameCtrl, suffix: '.pdf'),
          const SizedBox(height: 16),

          _fieldLabel('Quality'),
          _dropdownField<String>(
            value: _pdfQuality,
            items: const ['High (print)', 'Medium (screen)', 'Low (email)'],
            onChanged: (v) => setState(() => _pdfQuality = v ?? _pdfQuality),
          ),
          const SizedBox(height: 16),

          _fieldLabel('Slide range'),
          _slideRangePicker(),
          const SizedBox(height: 16),

          _checkboxRow(
            label: 'Include speaker notes',
            value: _pdfIncludeNotes,
            onChanged: (v) => setState(() => _pdfIncludeNotes = v ?? false),
          ),
          const SizedBox(height: 6),
          _checkboxRow(
            label: 'Include slide numbers',
            value: _pdfIncludeSlideNumbers,
            onChanged: (v) => setState(() => _pdfIncludeSlideNumbers = v ?? true),
          ),
          const SizedBox(height: 16),

          _fieldLabel('Handout layout'),
          _handoutLayoutPicker(),
          const SizedBox(height: 24),

          _exportButton('Export PDF', Icons.picture_as_pdf),
        ],
      ),
    );
  }

  Widget _slideRangePicker() {
    return Column(
      children: [
        Row(
          children: [
            _radioOption(_SlideRange.all, 'All slides', _pdfSlideRange,
                (v) => setState(() => _pdfSlideRange = v!)),
            const SizedBox(width: 16),
            _radioOption(_SlideRange.current, 'Current slide', _pdfSlideRange,
                (v) => setState(() => _pdfSlideRange = v!)),
            const SizedBox(width: 16),
            _radioOption(_SlideRange.custom, 'Custom', _pdfSlideRange,
                (v) => setState(() => _pdfSlideRange = v!)),
          ],
        ),
        if (_pdfSlideRange == _SlideRange.custom) ...[
          const SizedBox(height: 8),
          TextField(
            controller: _pdfCustomRangeCtrl,
            style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 13),
            decoration: InputDecoration(
              hintText: 'e.g. 1-3, 5, 7-9',
              hintStyle: const TextStyle(fontFamily: 'Segoe UI', fontSize: 11),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(5),
                borderSide: const BorderSide(color: _kBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(5),
                borderSide: const BorderSide(color: _kOrange),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _radioOption<T>(
    T value,
    String label,
    T groupValue,
    void Function(T?) onChanged,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<T>(
          value: value,
          groupValue: groupValue,
          onChanged: onChanged,
          activeColor: _kOrange,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        Text(
          label,
          style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
        ),
      ],
    );
  }

  Widget _handoutLayoutPicker() {
    const layouts = [
      (HandoutLayout.onePerPage, '1'),
      (HandoutLayout.twoPerPage, '2'),
      (HandoutLayout.threePerPage, '3'),
      (HandoutLayout.fourPerPage, '4'),
      (HandoutLayout.sixPerPage, '6'),
      (HandoutLayout.ninePerPage, '9'),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: layouts.map(((HandoutLayout, String) entry) {
        final selected = _pdfHandoutLayout == entry.$1;
        return GestureDetector(
          onTap: () => setState(() => _pdfHandoutLayout = entry.$1),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            width: 52,
            height: 44,
            decoration: BoxDecoration(
              color: selected ? _kSelectedBg : const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: selected ? _kOrange : _kBorder,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  entry.$2,
                  style: TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: selected ? _kOrange : const Color(0xFF555555),
                  ),
                ),
                Text(
                  'slide${entry.$2 == '1' ? '' : 's'}',
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 8,
                    color: Color(0xFF888888),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── Image (PNG/JPEG) Panel ─────────────────────────────────────────────────

  Widget _buildImagePanel() {
    final isJpeg = _format == _ExportFormat.jpeg;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _panelHeader(
            isJpeg ? 'Export as JPEG Images' : 'Export as PNG Images',
            isJpeg ? Icons.photo : Icons.image,
          ),
          const SizedBox(height: 20),

          _fieldLabel('Export folder'),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F8F8),
                    border: Border.all(color: _kBorder),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    _imgFolderPath.isEmpty ? 'No folder selected' : _imgFolderPath,
                    style: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 12,
                      color: Color(0xFF444444),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _pickDestinationFolder,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF333333),
                  side: const BorderSide(color: _kBorder),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                ),
                child: const Text('Browse…', style: TextStyle(fontFamily: 'Segoe UI')),
              ),
            ],
          ),
          const SizedBox(height: 16),

          _fieldLabel('Scale'),
          _dropdownField<String>(
            value: _imgScale,
            items: const ['1x', '2x', '3x'],
            onChanged: (v) => setState(() => _imgScale = v ?? '2x'),
          ),
          const SizedBox(height: 6),
          Text(
            '2x = ${(800 * _scaleValue()).round()}×${(600 * _scaleValue()).round()} px per slide',
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 10,
              color: Color(0xFF888888),
            ),
          ),

          if (isJpeg) ...[
            const SizedBox(height: 16),
            _fieldLabel('JPEG quality: ${_jpegQuality.round()}'),
            Slider(
              value: _jpegQuality,
              min: 60,
              max: 100,
              divisions: 40,
              activeColor: _kOrange,
              onChanged: (v) => setState(() => _jpegQuality = v),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text('60 (smaller file)',
                    style: TextStyle(fontFamily: 'Segoe UI', fontSize: 10, color: Color(0xFF888888))),
                Text('100 (lossless)',
                    style: TextStyle(fontFamily: 'Segoe UI', fontSize: 10, color: Color(0xFF888888))),
              ],
            ),
          ],

          const SizedBox(height: 24),
          _exportButton('Export Images', Icons.image),
        ],
      ),
    );
  }

  // ── Disabled panel ─────────────────────────────────────────────────────────

  Widget _buildDisabledPanel() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _format.icon,
            size: 48,
            color: const Color(0xFFCCCCCC),
          ),
          const SizedBox(height: 12),
          Text(
            '${_format.label} — Coming Soon',
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFFAAAAAA),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'This export format is not yet available.',
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 12,
              color: Color(0xFFBBBBBB),
            ),
          ),
        ],
      ),
    );
  }

  // ── Progress bar ───────────────────────────────────────────────────────────

  Widget _buildProgressBar() {
    if (!_exporting) return const SizedBox.shrink();
    return LinearProgressIndicator(
      value: _progress > 0 ? _progress : null,
      backgroundColor: const Color(0xFFEEEEEE),
      valueColor: const AlwaysStoppedAnimation<Color>(_kOrange),
      minHeight: 3,
    );
  }

  // ── Bottom bar ─────────────────────────────────────────────────────────────

  Widget _buildBottomBar(BuildContext context, Presentation presentation) {
    final displayPath = _format == _ExportFormat.png || _format == _ExportFormat.jpeg
        ? _imgFolderPath
        : _destPath;

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Color(0xFFF8F8F8),
        border: Border(top: BorderSide(color: _kBorder)),
      ),
      child: Row(
        children: [
          const Text(
            'Destination: ',
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF444444),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: _kBorder),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                displayPath.isEmpty ? 'Not set' : displayPath,
                style: const TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 11,
                  color: Color(0xFF222222),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: () {
              if (_format == _ExportFormat.png || _format == _ExportFormat.jpeg) {
                _pickDestinationFolder();
              } else if (_format == _ExportFormat.pptx) {
                _pickDestinationFile(extension: 'pptx');
              } else if (_format == _ExportFormat.pdf) {
                _pickDestinationFile(extension: 'pdf');
              }
            },
            style: TextButton.styleFrom(foregroundColor: _kOrange),
            child: const Text(
              'Change…',
              style: TextStyle(fontFamily: 'Segoe UI', fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF444444),
              side: const BorderSide(color: _kBorder),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
            ),
            child: const Text('Cancel', style: TextStyle(fontFamily: 'Segoe UI')),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: (_exporting || _format.isDisabled)
                ? null
                : () => _doExport(presentation),
            icon: _exporting
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.download, size: 16),
            label: Text(
              _exporting ? 'Exporting…' : 'Export',
              style: const TextStyle(fontFamily: 'Segoe UI', fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kOrange,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFFE0A898),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
            ),
          ),
        ],
      ),
    );
  }

  // ── Shared UI helpers ──────────────────────────────────────────────────────

  Widget _panelHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: _kOrange, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A1A1A),
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Segoe UI',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF333333),
        ),
      ),
    );
  }

  Widget _textField(TextEditingController ctrl, {String? suffix}) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 13),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        suffixText: suffix,
        suffixStyle: const TextStyle(
          fontFamily: 'Segoe UI',
          fontSize: 12,
          color: Color(0xFF888888),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: _kBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: _kOrange),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: _kBorder),
        ),
      ),
    );
  }

  Widget _dropdownField<T>({
    required T value,
    required List<T> items,
    required void Function(T?) onChanged,
  }) {
    return DropdownButtonFormField<T>(
      value: value,
      items: items
          .map((e) => DropdownMenuItem<T>(
                value: e,
                child: Text(
                  e.toString(),
                  style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
                ),
              ))
          .toList(),
      onChanged: onChanged,
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: _kBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: _kOrange),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: _kBorder),
        ),
      ),
      dropdownColor: Colors.white,
      style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12, color: Color(0xFF222222)),
    );
  }

  Widget _checkboxRow({
    required String label,
    required bool value,
    required void Function(bool?) onChanged,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 20,
          height: 20,
          child: Checkbox(
            value: value,
            onChanged: onChanged,
            activeColor: _kOrange,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 12,
            color: Color(0xFF333333),
          ),
        ),
      ],
    );
  }

  Widget _exportButton(String label, IconData icon) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _exporting
            ? null
            : () {
                final presentation = ref.read(presentationControllerProvider);
                _doExport(presentation);
              },
        icon: Icon(icon, size: 16),
        label: Text(
          label,
          style: const TextStyle(
            fontFamily: 'Segoe UI',
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _kOrange,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFE0A898),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
    );
  }
}
