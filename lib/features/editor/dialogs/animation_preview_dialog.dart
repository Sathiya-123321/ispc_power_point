import 'package:flutter/material.dart';

import '../../../data/models/presentation.dart';
import '../../../data/models/slide.dart';
import '../../present/animated_slide_view.dart';

/// Plays the slide's real animation sequence in a compact preview window.
/// Shared by Animations â†’ Preview and the Animation Pane play button.
Future<void> showAnimationPreview(
  BuildContext context,
  Presentation presentation,
  Slide slide,
) async {
  debugPrint(
    '[ANIMATION PREVIEW OPEN] '
    'slide=${slide.id} animations=${slide.animations.length}',
  );
  if (slide.animations.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('This slide has no animations to preview.'),
        duration: Duration(milliseconds: 1200),
      ),
    );
    return;
  }
  await showDialog<void>(
    context: context,
    barrierColor: const Color(0xCC000000),
    builder: (_) {
      debugPrint('[ANIMATION PREVIEW ENGINE MOUNT]');
      return _AnimationPreviewDialog(presentation: presentation, slide: slide);
    },
  );
}

class _AnimationPreviewDialog extends StatefulWidget {
  final Presentation presentation;
  final Slide slide;

  const _AnimationPreviewDialog({
    required this.presentation,
    required this.slide,
  });

  @override
  State<_AnimationPreviewDialog> createState() =>
      _AnimationPreviewDialogState();
}

class _AnimationPreviewDialogState extends State<_AnimationPreviewDialog> {
  int _run = 0;

  @override
  Widget build(BuildContext context) {
    final count = widget.slide.animations.length;
    return Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
              child: Row(
                children: [
                  Text(
                    'Animation Preview Â· $count '
                    '${count == 1 ? 'effect' : 'effects'}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Segoe UI',
                      fontSize: 13,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 20,
                    ),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 700,
                  maxHeight: 525,
                ),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: AnimatedSlideView(
                      key: ValueKey(_run),
                      presentation: widget.presentation,
                      slide: widget.slide,
                      autoStart: true,
                      autoAdvanceGroups: true,
                      showPlaceholders: false,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: () => setState(() => _run++),
                    icon: const Icon(Icons.replay, size: 18),
                    label: const Text('Play Again'),
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                  ),
                  const SizedBox(width: 16),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                    ),
                    child: const Text('Close'),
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
