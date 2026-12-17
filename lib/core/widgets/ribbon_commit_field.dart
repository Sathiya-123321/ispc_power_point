import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Compact numeric/text ribbon field that commits on Enter or when focus
/// leaves. Shared by Transitions and Animations so timing editors behave
/// identically instead of growing separate implementations.
class RibbonCommitField extends StatefulWidget {
  final double width;
  final String value;
  final String tooltip;
  final ValueChanged<String> onCommit;
  final bool lightStyle;
  final bool enabled;

  const RibbonCommitField({
    super.key,
    required this.width,
    required this.value,
    required this.tooltip,
    required this.onCommit,
    this.lightStyle = false,
    this.enabled = true,
  });

  @override
  State<RibbonCommitField> createState() => _RibbonCommitFieldState();
}

class _RibbonCommitFieldState extends State<RibbonCommitField> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _focusNode = FocusNode();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant RibbonCommitField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focusNode.hasFocus && oldWidget.value != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  void _commit() {
    widget.onCommit(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        width: widget.width,
        height: 24,
        decoration: BoxDecoration(
          color: widget.enabled ? AppColors.surface : AppColors.surfaceAlt,
          border: Border.all(
            color: _focused ? AppColors.accent : AppColors.borderStrong,
            width: _focused ? 1.4 : 1.0,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: TextField(
          controller: _controller,
          focusNode: _focusNode,
          enabled: widget.enabled,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppTextStyles.interfaceFontFamily,
            fontSize: 11,
            color: AppColors.text,
          ),
          decoration: const InputDecoration(
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            filled: false,
            isDense: true,
            contentPadding: EdgeInsets.zero,
          ),
          onSubmitted: (_) => _commit(),
          onTapOutside: (_) {
            if (_focusNode.hasFocus) {
              _focusNode.unfocus();
              _commit();
            }
          },
        ),
      ),
    );
  }
}

/// Small up/down arrows attached to a [RibbonCommitField].
class RibbonStepButtons extends StatelessWidget {
  final VoidCallback onUp;
  final VoidCallback onDown;
  final bool lightStyle;
  final bool enabled;

  const RibbonStepButtons({
    super.key,
    required this.onUp,
    required this.onDown,
    this.lightStyle = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final Color color = enabled ? AppColors.textSecondary : AppColors.disabled;
    return SizedBox(
      width: 15,
      height: 24,
      child: Column(
        children: [
          Expanded(
            child: InkWell(
              onTap: enabled ? onUp : null,
              child: Center(
                child: Icon(
                  Icons.keyboard_arrow_up_rounded,
                  size: 14,
                  color: color,
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: enabled ? onDown : null,
              child: Center(
                child: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 14,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
