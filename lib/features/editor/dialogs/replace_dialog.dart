import 'package:flutter/material.dart';

import '../../../core/responsive/app_layout.dart';
import '../../../core/theme/app_colors.dart';

class ReplaceDialog extends StatefulWidget {
  final void Function(
    String find,
    String replace,
    bool matchCase,
    bool wholeWords,
    bool allSlides,
  )
  onReplace;
  final void Function(
    String find,
    String replace,
    bool matchCase,
    bool wholeWords,
  )
  onReplaceAll;
  final void Function(String find, bool matchCase, bool wholeWords) onFindNext;

  const ReplaceDialog({
    super.key,
    required this.onReplace,
    required this.onReplaceAll,
    required this.onFindNext,
  });

  @override
  State<ReplaceDialog> createState() => _ReplaceDialogState();
}

class _ReplaceDialogState extends State<ReplaceDialog> {
  final TextEditingController _findController = TextEditingController();
  final TextEditingController _replaceController = TextEditingController();
  bool _matchCase = false;
  bool _wholeWords = false;

  @override
  void initState() {
    super.initState();
    _findController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _findController.dispose();
    _replaceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool canFind = _findController.text.trim().isNotEmpty;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      child: Container(
        width: useMobileLayout(context) ? double.infinity : 440,
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFF707070)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title bar
            Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFE5EEF9), Color(0xFFC7DBF2)],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
              ),
              child: Row(
                children: [
                  const Text(
                    'Replace',
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  InkWell(
                    onTap: () {},
                    child: Container(
                      width: 16,
                      height: 16,
                      alignment: Alignment.center,
                      child: const Text(
                        '?',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 16,
                      height: 16,
                      alignment: Alignment.center,
                      child: const Icon(Icons.close, size: 12),
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(14.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Form fields & checkboxes
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const SizedBox(
                              width: 80,
                              child: Text(
                                'Fi<u>n</u>d what:',
                                style: TextStyle(
                                  fontFamily: 'Segoe UI',
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                height: 24,
                                color: Colors.white,
                                child: TextField(
                                  controller: _findController,
                                  style: const TextStyle(
                                    fontFamily: 'Segoe UI',
                                    fontSize: 12,
                                  ),
                                  decoration: const InputDecoration(
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 4,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.zero,
                                    ),
                                    isDense: true,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const SizedBox(
                              width: 80,
                              child: Text(
                                'Re<u>p</u>lace with:',
                                style: TextStyle(
                                  fontFamily: 'Segoe UI',
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                height: 24,
                                color: Colors.white,
                                child: TextField(
                                  controller: _replaceController,
                                  style: const TextStyle(
                                    fontFamily: 'Segoe UI',
                                    fontSize: 12,
                                  ),
                                  decoration: const InputDecoration(
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 4,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.zero,
                                    ),
                                    isDense: true,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Checkbox(
                              value: _matchCase,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                              onChanged: (v) =>
                                  setState(() => _matchCase = v ?? false),
                            ),
                            const Text(
                              'Match <u>c</u>ase',
                              style: TextStyle(
                                fontFamily: 'Segoe UI',
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Checkbox(
                              value: _wholeWords,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                              onChanged: (v) =>
                                  setState(() => _wholeWords = v ?? false),
                            ),
                            const Text(
                              'Find whole <u>w</u>ords only',
                              style: TextStyle(
                                fontFamily: 'Segoe UI',
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Action buttons at right
                  Column(
                    children: [
                      _dialogButton(
                        '<u>F</u>ind Next',
                        canFind
                            ? () {
                                widget.onFindNext(
                                  _findController.text,
                                  _matchCase,
                                  _wholeWords,
                                );
                              }
                            : null,
                      ),
                      const SizedBox(height: 6),
                      _dialogButton('Close', () => Navigator.pop(context)),
                      const SizedBox(height: 6),
                      _dialogButton(
                        '<u>R</u>eplace',
                        canFind
                            ? () {
                                widget.onReplace(
                                  _findController.text,
                                  _replaceController.text,
                                  _matchCase,
                                  _wholeWords,
                                  true,
                                );
                              }
                            : null,
                      ),
                      const SizedBox(height: 6),
                      _dialogButton(
                        'Replace <u>A</u>ll',
                        canFind
                            ? () {
                                widget.onReplaceAll(
                                  _findController.text,
                                  _replaceController.text,
                                  _matchCase,
                                  _wholeWords,
                                );
                              }
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dialogButton(String label, VoidCallback? onPressed) {
    return SizedBox(
      width: 90,
      height: 24,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: onPressed != null
              ? Colors.white
              : const Color(0xFFF5F5F5),
          side: BorderSide(
            color: onPressed != null
                ? const Color(0xFF707070)
                : const Color(0xFFCCCCCC),
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
        ),
        child: Text(
          label.replaceAll('<u>', '').replaceAll('</u>', ''),
          style: TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 11,
            color: onPressed != null
                ? const Color(0xFF111111)
                : const Color(0xFF9E9E9E),
          ),
        ),
      ),
    );
  }
}

class ReplaceFontsDialog extends StatefulWidget {
  final List<String> availableFonts;
  final String currentFont;
  final void Function(String replaceFont, String withFont) onReplaceFont;

  const ReplaceFontsDialog({
    super.key,
    required this.availableFonts,
    required this.currentFont,
    required this.onReplaceFont,
  });

  @override
  State<ReplaceFontsDialog> createState() => _ReplaceFontsDialogState();
}

class _ReplaceFontsDialogState extends State<ReplaceFontsDialog> {
  late String _replaceFont;
  late String _withFont;

  @override
  void initState() {
    super.initState();
    _replaceFont = widget.currentFont;
    _withFont = widget.availableFonts.firstWhere(
      (f) => f != _replaceFont,
      orElse: () => 'Arial',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      child: Container(
        width: useMobileLayout(context) ? double.infinity : 380,
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFF707070)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFE5EEF9), Color(0xFFC7DBF2)],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
              ),
              child: Row(
                children: [
                  const Text(
                    'Replace Font',
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.close, size: 12),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                children: [
                  Row(
                    children: [
                      const SizedBox(
                        width: 70,
                        child: Text(
                          'Replace:',
                          style: TextStyle(
                            fontFamily: 'Segoe UI',
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Expanded(
                        child: DropdownButton<String>(
                          value: _replaceFont,
                          isDense: true,
                          isExpanded: true,
                          items: widget.availableFonts
                              .map(
                                (f) => DropdownMenuItem(
                                  value: f,
                                  child: Text(
                                    f,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _replaceFont = v ?? _replaceFont),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const SizedBox(
                        width: 70,
                        child: Text(
                          'With:',
                          style: TextStyle(
                            fontFamily: 'Segoe UI',
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Expanded(
                        child: DropdownButton<String>(
                          value: _withFont,
                          isDense: true,
                          isExpanded: true,
                          items: widget.availableFonts
                              .map(
                                (f) => DropdownMenuItem(
                                  value: f,
                                  child: Text(
                                    f,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _withFont = v ?? _withFont),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          widget.onReplaceFont(_replaceFont, _withFont);
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.mainButton,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                        child: const Text(
                          'Replace',
                          style: TextStyle(
                            fontFamily: 'Segoe UI',
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                        child: const Text(
                          'Close',
                          style: TextStyle(
                            fontFamily: 'Segoe UI',
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
