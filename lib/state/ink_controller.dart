import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Review → Hide Ink. The flag only affects rendering; the stroke data stays
/// attached to the slides and reappears when ink is shown again.
class HideInkController extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;

  void setHidden(bool hidden) => state = hidden;
}

final hideInkProvider = NotifierProvider<HideInkController, bool>(
  HideInkController.new,
);
