import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/models/animation_effect.dart';
import '../data/models/comment.dart';
import '../data/models/ink_stroke.dart';
import '../data/models/presentation.dart';
import '../data/models/slide.dart';
import '../data/models/slide_element.dart';
import '../data/models/slide_recording.dart';
import '../data/models/transition_effect.dart';

class PresentationController extends Notifier<Presentation> {
  final List<Presentation> _undoStack = [];
  final List<Presentation> _redoStack = [];

  @override
  Presentation build() {
    const uuid = Uuid();
    final firstSlide = Slide.createDefault(
      index: 1,
      layout: SlideLayoutType.titleSlide,
    );
    return Presentation(
      id: uuid.v4(),
      title: 'Presentation1 - ISPC POWER POINT',
      slides: [firstSlide],
    );
  }

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  void _recordHistory() {
    _undoStack.add(state);
    _redoStack.clear();
  }

  void undo() {
    if (_undoStack.isNotEmpty) {
      _redoStack.add(state);
      state = _undoStack.removeLast();
    }
  }

  void redo() {
    if (_redoStack.isNotEmpty) {
      _undoStack.add(state);
      state = _redoStack.removeLast();
    }
  }

  void setTitle(String newTitle) {
    _recordHistory();
    state = state.copyWith(title: newTitle);
  }

  void addSlide({
    SlideLayoutType layout = SlideLayoutType.titleAndContent,
    int? insertAfterIndex,
  }) {
    _recordHistory();
    final newSlide = Slide.createDefault(
      index: (insertAfterIndex ?? state.slides.length) + 1,
      layout: layout,
    );
    final currentList = List<Slide>.from(state.slides);
    final indexToInsert =
        insertAfterIndex != null && insertAfterIndex < currentList.length
        ? insertAfterIndex + 1
        : currentList.length;
    currentList.insert(indexToInsert, newSlide);

    for (int i = 0; i < currentList.length; i++) {
      currentList[i] = currentList[i].copyWith(index: i + 1);
    }
    state = state.copyWith(slides: currentList);
  }

  void duplicateSlide(int slideIndex) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final target = state.slides[slideIndex];
    const uuid = Uuid();
    final duplicated = target.copyWith(id: uuid.v4(), index: slideIndex + 2);
    final currentList = List<Slide>.from(state.slides);
    currentList.insert(slideIndex + 1, duplicated);
    for (int i = 0; i < currentList.length; i++) {
      currentList[i] = currentList[i].copyWith(index: i + 1);
    }
    state = state.copyWith(slides: currentList);
  }

  void deleteSlide(int slideIndex) {
    if (state.slides.length <= 1 ||
        slideIndex < 0 ||
        slideIndex >= state.slides.length) {
      return;
    }
    _recordHistory();
    final currentList = List<Slide>.from(state.slides);
    currentList.removeAt(slideIndex);
    for (int i = 0; i < currentList.length; i++) {
      currentList[i] = currentList[i].copyWith(index: i + 1);
    }
    state = state.copyWith(slides: currentList);
  }

  void reorderSlide(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= state.slides.length) return;
    if (newIndex < 0 || newIndex > state.slides.length) return;
    _recordHistory();
    final currentList = List<Slide>.from(state.slides);
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final item = currentList.removeAt(oldIndex);
    currentList.insert(newIndex, item);
    for (int i = 0; i < currentList.length; i++) {
      currentList[i] = currentList[i].copyWith(index: i + 1);
    }
    state = state.copyWith(slides: currentList);
  }

  void changeSlideLayout(int slideIndex, SlideLayoutType layout) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final target = state.slides[slideIndex];
    final updated = Slide.createDefault(index: target.index, layout: layout)
        .copyWith(
          id: target.id,
          notes: target.notes,
          transition: target.transition,
        );
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = updated;
    state = state.copyWith(slides: currentList);
  }

  void resetSlide(int slideIndex) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    changeSlideLayout(slideIndex, state.slides[slideIndex].layout);
  }

  void updateSlideNotes(int slideIndex, String notes) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = currentList[slideIndex].copyWith(notes: notes);
    state = state.copyWith(slides: currentList);
  }

  // â”€â”€ Review comments â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  void addComment(int slideIndex, Comment comment) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(
      comments: [...slide.comments, comment],
    );
    state = state.copyWith(slides: currentList);
  }

  void deleteComment(int slideIndex, String commentId) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final slide = state.slides[slideIndex];
    if (!slide.comments.any((comment) => comment.id == commentId)) return;
    _recordHistory();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(
      comments: slide.comments
          .where((comment) => comment.id != commentId)
          .toList(),
    );
    state = state.copyWith(slides: currentList);
  }

  void setMarkedFinal(bool value) {
    if (state.isMarkedFinal == value) return;
    _recordHistory();
    state = state.copyWith(isMarkedFinal: value);
  }

  // â”€â”€ Record workspace â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Stores a finished slide recording and its real capture duration. The
  /// duration becomes the slide's rehearsed timing so Slide Show can replay
  /// the deck with the narration.
  void saveSlideRecording(int slideIndex, SlideRecording recording) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final duration = recording.durationMs.clamp(0, 24 * 60 * 60 * 1000);
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = currentList[slideIndex].copyWith(
      recording: recording,
      rehearsedDurationMs: duration,
      clearRehearsedDuration: false,
    );
    _recordHistory();
    state = state.copyWith(slides: currentList);
  }

  /// Records a timing-only slide (microphone and camera both off) without
  /// discarding an existing narration recording.
  void saveSlideTiming(int slideIndex, int durationMs) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = currentList[slideIndex].copyWith(
      rehearsedDurationMs: durationMs.clamp(0, 24 * 60 * 60 * 1000),
      clearRehearsedDuration: false,
    );
    _recordHistory();
    state = state.copyWith(slides: currentList);
  }

  /// Removes one slide's recording and its timing.
  void clearSlideRecording(int slideIndex) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final slide = state.slides[slideIndex];
    if (slide.recording == null && slide.rehearsedDurationMs == null) return;
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(
      clearRecording: true,
      clearRehearsedDuration: true,
    );
    _recordHistory();
    state = state.copyWith(slides: currentList);
  }

  /// Removes narration, webcam clips and timings from every slide.
  void clearAllRecordings() {
    if (!state.slides.any(
      (slide) => slide.recording != null || slide.rehearsedDurationMs != null,
    )) {
      return;
    }
    final currentList = state.slides
        .map(
          (slide) => slide.copyWith(
            clearRecording: true,
            clearRehearsedDuration: true,
          ),
        )
        .toList();
    _recordHistory();
    state = state.copyWith(slides: currentList);
  }

  /// Apply transition + advance settings to the selected slide.
  void updateSlideTransition(int slideIndex, TransitionEffect transition) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = currentList[slideIndex].copyWith(
      transition: transition,
    );
    state = state.copyWith(slides: currentList);
  }

  /// Copy the selected transition settings to every slide.
  void applyTransitionToAllSlides(TransitionEffect transition) {
    _recordHistory();
    final currentList = state.slides
        .map((slide) => slide.copyWith(transition: transition))
        .toList();
    state = state.copyWith(slides: currentList);
  }

  // â”€â”€ Object animations â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Appends an animation to the slide's real playback sequence.
  void addAnimation(int slideIndex, AnimationEffect animation) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final updated = List<AnimationEffect>.from(slide.animations)
      ..add(_clampAnimation(animation));
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(animations: updated);
    state = state.copyWith(slides: currentList);
  }

  /// Appends several animations in one undo step (Animation Painter).
  void addAnimations(int slideIndex, List<AnimationEffect> animations) {
    if (slideIndex < 0 ||
        slideIndex >= state.slides.length ||
        animations.isEmpty) {
      return;
    }
    _recordHistory();
    final slide = state.slides[slideIndex];
    final updated = List<AnimationEffect>.from(slide.animations)
      ..addAll(animations.map(_clampAnimation));
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(animations: updated);
    state = state.copyWith(slides: currentList);
  }

  void updateAnimation(
    int slideIndex,
    String animationId,
    AnimationEffect Function(AnimationEffect animation) update,
  ) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final slide = state.slides[slideIndex];
    final index = slide.animations.indexWhere(
      (animation) => animation.id == animationId,
    );
    if (index < 0) return;
    _recordHistory();
    final updated = List<AnimationEffect>.from(slide.animations);
    updated[index] = _clampAnimation(update(updated[index]));
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(animations: updated);
    state = state.copyWith(slides: currentList);
  }

  void removeAnimation(int slideIndex, String animationId) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final slide = state.slides[slideIndex];
    if (!slide.animations.any((animation) => animation.id == animationId)) {
      return;
    }
    _recordHistory();
    final updated = slide.animations
        .where((animation) => animation.id != animationId)
        .toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(animations: updated);
    state = state.copyWith(slides: currentList);
  }

  void removeAnimationsForElement(int slideIndex, String elementId) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final slide = state.slides[slideIndex];
    if (!slide.animations.any(
      (animation) => animation.elementId == elementId,
    )) {
      return;
    }
    _recordHistory();
    final updated = slide.animations
        .where((animation) => animation.elementId != elementId)
        .toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(animations: updated);
    state = state.copyWith(slides: currentList);
  }

  /// Moves an animation one position earlier (-1) or later (+1). Returns true
  /// when the sequence actually changed.
  bool moveAnimation(int slideIndex, String animationId, int delta) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return false;
    final slide = state.slides[slideIndex];
    final index = slide.animations.indexWhere(
      (animation) => animation.id == animationId,
    );
    if (index < 0) return false;
    final target = (index + delta).clamp(0, slide.animations.length - 1);
    if (target == index) return false;
    _recordHistory();
    final updated = List<AnimationEffect>.from(slide.animations);
    final animation = updated.removeAt(index);
    updated.insert(target, animation);
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(animations: updated);
    state = state.copyWith(slides: currentList);
    return true;
  }

  /// Copies animations onto another object, assigning fresh animation ids.
  void applyAnimationPainter(
    int slideIndex,
    String targetElementId,
    List<AnimationEffect> source,
  ) {
    if (source.isEmpty) return;
    const uuid = Uuid();
    final copies = source
        .map(
          (animation) => animation.copyWith(
            id: uuid.v4(),
            elementId: targetElementId,
            triggerElementId: animation.triggerElementId == targetElementId
                ? ''
                : animation.triggerElementId,
          ),
        )
        .toList();
    addAnimations(slideIndex, copies);
  }

  AnimationEffect _clampAnimation(AnimationEffect animation) {
    return animation.copyWith(
      durationMs: animation.durationMs.clamp(10, 60000),
      delayMs: animation.delayMs.clamp(0, 60000),
    );
  }

  void toggleSlideHidden(int slideIndex) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final slide = state.slides[slideIndex];
    _recordHistory();
    final updatedSlides = List<Slide>.from(state.slides);
    updatedSlides[slideIndex] = slide.copyWith(isHidden: !slide.isHidden);
    state = state.copyWith(slides: updatedSlides);
  }

  void setSlideRehearsedDuration(int slideIndex, int? milliseconds) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final slide = state.slides[slideIndex];
    _recordHistory();
    final updatedSlides = List<Slide>.from(state.slides);
    updatedSlides[slideIndex] = slide.copyWith(
      rehearsedDurationMs: milliseconds,
      clearRehearsedDuration: milliseconds == null,
    );
    state = state.copyWith(slides: updatedSlides);
  }

  void updateElementText(int slideIndex, String elementId, String newText) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final slide = state.slides[slideIndex];
    final updatedElements = slide.elements.map((el) {
      if (el.id == elementId) {
        return el.copyWith(text: newText);
      }
      return el;
    }).toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updatedElements);
    state = state.copyWith(slides: currentList);
  }

  void updateElementLink(int slideIndex, String elementId, String linkUrl) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final updatedElements = slide.elements.map((el) {
      if (el.id == elementId) {
        return el.copyWith(linkUrl: linkUrl);
      }
      return el;
    }).toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updatedElements);
    state = state.copyWith(slides: currentList);
  }

  void updateElementAction(
    int slideIndex,
    String elementId,
    String actionType,
  ) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final updatedElements = slide.elements.map((el) {
      if (el.id == elementId) {
        return el.copyWith(actionType: actionType);
      }
      return el;
    }).toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updatedElements);
    state = state.copyWith(slides: currentList);
  }

  /// Adds a pen/highlighter stroke captured during Slide Show.
  void addInkStroke(int slideIndex, InkStroke stroke) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    if (stroke.points.length < 2) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(
      inkStrokes: [...slide.inkStrokes, stroke],
    );
    state = state.copyWith(slides: currentList);
  }

  /// Removes every annotation from a slide (the Slide Show eraser).
  void clearInkStrokes(int slideIndex) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final slide = state.slides[slideIndex];
    if (slide.inkStrokes.isEmpty) return;
    _recordHistory();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(inkStrokes: const []);
    state = state.copyWith(slides: currentList);
  }

  void updateElementBounds(
    int slideIndex,
    String elementId, {
    double? x,
    double? y,
    double? width,
    double? height,
    double? rotation,
  }) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    const double slideWidth = 800.0;
    const double slideHeight = 600.0;

    final slide = state.slides[slideIndex];
    final sourceIndex = slide.elements.indexWhere((e) => e.id == elementId);
    if (sourceIndex < 0) return;
    final source = slide.elements[sourceIndex];

    // A bounds-only update is a drag; move every member of the same group too.
    final bool isMove = width == null && height == null && rotation == null;
    final double dx = (x ?? source.x) - source.x;
    final double dy = (y ?? source.y) - source.y;

    double clampX(double value, double w) =>
        value.clamp(0.0, (slideWidth - w).clamp(0.0, slideWidth));
    double clampY(double value, double h) =>
        value.clamp(0.0, (slideHeight - h).clamp(0.0, slideHeight));

    final updatedElements = slide.elements.map((el) {
      if (el.id == elementId) {
        final double finalW = (width ?? el.width).clamp(20.0, slideWidth);
        final double finalH = (height ?? el.height).clamp(20.0, slideHeight);
        return el.copyWith(
          x: clampX(x ?? el.x, finalW),
          y: clampY(y ?? el.y, finalH),
          width: finalW,
          height: finalH,
          rotation: rotation ?? el.rotation,
        );
      }
      if (isMove && el.groupId.isNotEmpty && el.groupId == source.groupId) {
        return el.copyWith(
          x: clampX(el.x + dx, el.width),
          y: clampY(el.y + dy, el.height),
        );
      }
      return el;
    }).toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updatedElements);
    state = state.copyWith(slides: currentList);
  }

  void updateElementFormatting(
    int slideIndex,
    String elementId, {
    String? fontFamily,
    double? fontSize,
    bool? isBold,
    bool? isItalic,
    bool? isUnderline,
    bool? isStrikethrough,
    bool? hasShadow,
    double? letterSpacing,
    Color? fontColor,
    TextAlign? alignment,
    bool? isBullet,
    bool? isNumbered,
    double? lineSpacing,
    bool? isVerticalText,
  }) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final updatedElements = slide.elements.map((el) {
      if (el.id == elementId) {
        return el.copyWith(
          fontFamily: fontFamily ?? el.fontFamily,
          fontSize: fontSize ?? el.fontSize,
          isBold: isBold ?? el.isBold,
          isItalic: isItalic ?? el.isItalic,
          isUnderline: isUnderline ?? el.isUnderline,
          isStrikethrough: isStrikethrough ?? el.isStrikethrough,
          hasShadow: hasShadow ?? el.hasShadow,
          letterSpacing: letterSpacing ?? el.letterSpacing,
          fontColor: fontColor ?? el.fontColor,
          alignment: alignment ?? el.alignment,
          isBullet: isBullet ?? el.isBullet,
          isNumbered: isNumbered ?? el.isNumbered,
          lineSpacing: lineSpacing ?? el.lineSpacing,
          isVerticalText: isVerticalText ?? el.isVerticalText,
        );
      }
      return el;
    }).toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updatedElements);
    state = state.copyWith(slides: currentList);
  }

  void deleteElement(int slideIndex, String elementId) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final updatedElements = slide.elements
        .where((el) => el.id != elementId)
        .toList();
    final updatedAnimations = slide.animations
        .where((animation) => animation.elementId != elementId)
        .map(
          (animation) => animation.triggerElementId == elementId
              ? animation.copyWith(triggerElementId: '')
              : animation,
        )
        .toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(
      elements: updatedElements,
      animations: updatedAnimations,
    );
    state = state.copyWith(slides: currentList);
  }

  void addElement(int slideIndex, SlideElement element) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    const double slideWidth = 800.0;
    const double slideHeight = 600.0;

    // Ensure inserted element stays inside slide bounds and is centered if requested
    double clampedW = element.width.clamp(20.0, slideWidth);
    double clampedH = element.height.clamp(20.0, slideHeight);
    double clampedX = element.x.clamp(
      0.0,
      (slideWidth - clampedW).clamp(0.0, slideWidth),
    );
    double clampedY = element.y.clamp(
      0.0,
      (slideHeight - clampedH).clamp(0.0, slideHeight),
    );

    final normalizedElement = element.copyWith(
      x: clampedX,
      y: clampedY,
      width: clampedW,
      height: clampedH,
    );

    final slide = state.slides[slideIndex];
    final updatedElements = List<SlideElement>.from(slide.elements)
      ..add(normalizedElement);
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updatedElements);
    state = state.copyWith(slides: currentList);
  }

  void bringElementToFront(int slideIndex, String elementId) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final elIndex = slide.elements.indexWhere((e) => e.id == elementId);
    if (elIndex == -1 || elIndex == slide.elements.length - 1) return;
    final currentList = List<Slide>.from(state.slides);
    final updatedElements = List<SlideElement>.from(slide.elements);
    final el = updatedElements.removeAt(elIndex);
    updatedElements.add(el);
    currentList[slideIndex] = slide.copyWith(elements: updatedElements);
    state = state.copyWith(slides: currentList);
  }

  void sendElementToBack(int slideIndex, String elementId) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final elIndex = slide.elements.indexWhere((e) => e.id == elementId);
    if (elIndex <= 0) return;
    final currentList = List<Slide>.from(state.slides);
    final updatedElements = List<SlideElement>.from(slide.elements);
    final el = updatedElements.removeAt(elIndex);
    updatedElements.insert(0, el);
    currentList[slideIndex] = slide.copyWith(elements: updatedElements);
    state = state.copyWith(slides: currentList);
  }

  void bringElementForward(int slideIndex, String elementId) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final elIndex = slide.elements.indexWhere((e) => e.id == elementId);
    if (elIndex == -1 || elIndex == slide.elements.length - 1) return;
    final currentList = List<Slide>.from(state.slides);
    final updatedElements = List<SlideElement>.from(slide.elements);
    final el = updatedElements.removeAt(elIndex);
    updatedElements.insert(elIndex + 1, el);
    currentList[slideIndex] = slide.copyWith(elements: updatedElements);
    state = state.copyWith(slides: currentList);
  }

  void sendElementBackward(int slideIndex, String elementId) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final elIndex = slide.elements.indexWhere((e) => e.id == elementId);
    if (elIndex <= 0) return;
    final currentList = List<Slide>.from(state.slides);
    final updatedElements = List<SlideElement>.from(slide.elements);
    final el = updatedElements.removeAt(elIndex);
    updatedElements.insert(elIndex - 1, el);
    currentList[slideIndex] = slide.copyWith(elements: updatedElements);
    state = state.copyWith(slides: currentList);
  }

  void rotateElement(int slideIndex, String elementId, double deltaDegrees) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final updatedElements = slide.elements.map((el) {
      if (el.id == elementId) {
        return el.copyWith(rotation: (el.rotation + deltaDegrees) % 360);
      }
      return el;
    }).toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updatedElements);
    state = state.copyWith(slides: currentList);
  }

  void alignElement(int slideIndex, String elementId, String alignmentType) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    const double slideWidth = 800.0;
    const double slideHeight = 600.0;
    final slide = state.slides[slideIndex];
    final updatedElements = slide.elements.map((el) {
      if (el.id == elementId) {
        double newX = el.x;
        double newY = el.y;
        switch (alignmentType) {
          case 'left':
            newX = 0;
            break;
          case 'center':
            newX = (slideWidth - el.width) / 2;
            break;
          case 'right':
            newX = slideWidth - el.width;
            break;
          case 'top':
            newY = 0;
            break;
          case 'middle':
            newY = (slideHeight - el.height) / 2;
            break;
          case 'bottom':
            newY = slideHeight - el.height;
            break;
        }
        return el.copyWith(x: newX, y: newY);
      }
      return el;
    }).toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updatedElements);
    state = state.copyWith(slides: currentList);
  }

  void replaceTextAcrossAllSlides({
    required String find,
    required String replace,
    required bool matchCase,
    required bool wholeWords,
  }) {
    if (find.isEmpty) return;
    _recordHistory();
    final updatedSlides = state.slides.map((slide) {
      final updatedElements = slide.elements.map((el) {
        if (el.text.isEmpty) return el;
        String newText = el.text;
        if (wholeWords) {
          final pattern = RegExp(
            '\\b${RegExp.escape(find)}\\b',
            caseSensitive: matchCase,
          );
          newText = newText.replaceAll(pattern, replace);
        } else {
          if (matchCase) {
            newText = newText.replaceAll(find, replace);
          } else {
            final pattern = RegExp(RegExp.escape(find), caseSensitive: false);
            newText = newText.replaceAll(pattern, replace);
          }
        }
        return el.copyWith(text: newText);
      }).toList();
      return slide.copyWith(elements: updatedElements);
    }).toList();
    state = state.copyWith(slides: updatedSlides);
  }

  void replaceFontAcrossAllSlides({
    required String replaceFont,
    required String withFont,
  }) {
    _recordHistory();
    final updatedSlides = state.slides.map((slide) {
      final updatedElements = slide.elements.map((el) {
        if (el.fontFamily == replaceFont) {
          return el.copyWith(fontFamily: withFont);
        }
        return el;
      }).toList();
      return slide.copyWith(elements: updatedElements);
    }).toList();
    state = state.copyWith(slides: updatedSlides);
  }

  void createBlankDeck({String title = 'Presentation1'}) {
    _recordHistory();
    const uuid = Uuid();
    final firstSlide = Slide.createDefault(
      index: 1,
      layout: SlideLayoutType.titleSlide,
    );
    state = Presentation(id: uuid.v4(), title: title, slides: [firstSlide]);
  }

  void createDeckFromTemplate({
    required String title,
    String? category,
    Color? backgroundColor,
    Color? accentColor,
    String? fontFamily,
  }) {
    _recordHistory();
    const uuid = Uuid();
    final firstSlide = Slide.createDefault(
      index: 1,
      layout: SlideLayoutType.titleSlide,
    );
    state = Presentation(
      id: uuid.v4(),
      title: title,
      slides: [firstSlide],
      themeName: category ?? 'Office',
      themePrimary: accentColor ?? const Color(0xFFD24726),
      themeSecondary: const Color(0xFF4472C4),
      themeFont: fontFamily ?? 'Calibri',
      slideBackground: backgroundColor ?? Colors.white,
    );
  }

  void loadDeck({required String title, String? deckId, int slideCount = 1}) {
    _recordHistory();
    const uuid = Uuid();
    final List<Slide> slides = [];
    for (int i = 0; i < (slideCount <= 0 ? 1 : slideCount); i++) {
      slides.add(
        Slide.createDefault(
          index: i + 1,
          layout: i == 0
              ? SlideLayoutType.titleSlide
              : SlideLayoutType.titleAndContent,
        ),
      );
    }
    state = Presentation(id: deckId ?? uuid.v4(), title: title, slides: slides);
  }

  // â”€â”€ File / document operations â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Replace the whole document with a parsed .pptx or a Recent entry.
  void loadPresentation(Presentation deck) {
    _recordHistory();
    state = deck;
  }

  /// Record the result of a real save without polluting the undo stack.
  void markSaved(Presentation deck) {
    state = deck;
  }

  // â”€â”€ Design theme operations â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Apply theme colours/font/background to the whole deck in one undo step.
  void applyTheme({
    String? name,
    Color? primary,
    Color? secondary,
    String? font,
    Color? background,
  }) {
    _recordHistory();
    final newPrimary = primary ?? state.themePrimary;
    final newSecondary = secondary ?? state.themeSecondary;
    final newFont = font ?? state.themeFont;

    final updatedSlides = state.slides.map((slide) {
      final updatedElements = slide.elements.map((el) {
        if (el.type == SlideElementType.text ||
            el.type == SlideElementType.icon) {
          return el.copyWith(
            fontFamily: newFont,
            fontColor: el.isBold ? newPrimary : const Color(0xFF222222),
          );
        }
        return el;
      }).toList();
      return slide.copyWith(elements: updatedElements);
    }).toList();

    state = state.copyWith(
      themeName: name ?? state.themeName,
      themePrimary: newPrimary,
      themeSecondary: newSecondary,
      themeFont: newFont,
      slideBackground: background ?? state.slideBackground,
      slides: updatedSlides,
    );
  }

  void setBackground(Color color) {
    _recordHistory();
    state = state.copyWith(slideBackground: color);
  }

  void setHideBackgroundGraphics(bool value) {
    _recordHistory();
    state = state.copyWith(hideBackgroundGraphics: value);
  }

  void applyShadowToAllSlides(bool enabled) {
    _recordHistory();
    final updatedSlides = state.slides.map((slide) {
      return slide.copyWith(
        elements: slide.elements
            .map((el) => el.copyWith(hasShadow: enabled))
            .toList(),
      );
    }).toList();
    state = state.copyWith(slides: updatedSlides);
  }

  // â”€â”€ Arrange grouping â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Group the selected object with objects it overlaps, or ungroup the group.
  void groupElements(int slideIndex, String elementId, String groupId) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final slide = state.slides[slideIndex];
    final source = slide.elements.where((e) => e.id == elementId).toList();
    if (source.isEmpty) return;
    _recordHistory();

    final targetGroup = groupId.isEmpty ? source.first.groupId : groupId;
    final updated = slide.elements.map((el) {
      if (groupId.isEmpty) {
        return el.groupId.isNotEmpty && el.groupId == targetGroup
            ? el.copyWith(groupId: '')
            : el;
      }
      final overlaps = source.any(
        (s) =>
            s.id == el.id ||
            (s.x < el.x + el.width &&
                s.x + s.width > el.x &&
                s.y < el.y + el.height &&
                s.y + s.height > el.y),
      );
      return overlaps ? el.copyWith(groupId: targetGroup) : el;
    }).toList();

    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updated);
    state = state.copyWith(slides: currentList);
  }

  // â”€â”€ Rich Insert object data â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Opens one undo step for a direct canvas cell-edit gesture. The first
  /// keystroke calls this, so an untouched focus change adds no empty history.
  void beginCellEdit() {
    _recordHistory();
  }

  void updateElementCell(
    int slideIndex,
    String elementId,
    int row,
    int column,
    String value,
  ) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final slide = state.slides[slideIndex];
    final updated = slide.elements.map((el) {
      if (el.id != elementId) return el;
      final cells = List<List<String>>.from(
        el.cellTexts.map((r) => List<String>.from(r)),
      );
      while (cells.length <= row) {
        cells.add(List<String>.filled(el.columns, ''));
      }
      while (cells[row].length <= column) {
        cells[row].add('');
      }
      cells[row][column] = value;
      return el.copyWith(cellTexts: cells);
    }).toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updated);
    state = state.copyWith(slides: currentList);
  }

  void updateElementData(
    int slideIndex,
    String elementId, {
    String? text,
      String? iconName,
      List<String>? chartLabels,
    List<double>? chartValues,
    List<String>? smartArtSteps,
    int? rows,
    int? columns,
    List<List<String>>? cellTexts,
    List<List<int>>? cellFillColors,
    List<List<int>>? cellTextColors,
    List<List<double>>? cellFontSizes,
    List<List<String>>? cellAlignments,
    List<double>? tableColumnWeights,
    List<double>? tableRowWeights,
    String? tableStyle,
  }) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final updated = slide.elements.map((el) {
      if (el.id != elementId) return el;
      return el.copyWith(
        text: text ?? el.text,
          iconName: iconName ?? el.iconName,
          chartLabels: chartLabels ?? el.chartLabels,
        chartValues: chartValues ?? el.chartValues,
        smartArtSteps: smartArtSteps ?? el.smartArtSteps,
        rows: rows ?? el.rows,
        columns: columns ?? el.columns,
        cellTexts: cellTexts ?? el.cellTexts,
        cellFillColors: cellFillColors ?? el.cellFillColors,
        cellTextColors: cellTextColors ?? el.cellTextColors,
        cellFontSizes: cellFontSizes ?? el.cellFontSizes,
        cellAlignments: cellAlignments ?? el.cellAlignments,
        tableColumnWeights: tableColumnWeights ?? el.tableColumnWeights,
        tableRowWeights: tableRowWeights ?? el.tableRowWeights,
        tableStyle: tableStyle ?? el.tableStyle,
      );
    }).toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updated);
    state = state.copyWith(slides: currentList);
  }

  /// Apply the Home ribbon's shape/text appearance controls in one undo step.
  void updateElementAppearance(
    int slideIndex,
    String elementId, {
    Color? fillColor,
    Color? outlineColor,
    String? effectStyle,
    String? verticalAlignment,
    int? textColumns,
  }) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final updated = slide.elements.map((el) {
      if (el.id != elementId) return el;
      return el.copyWith(
        fillColor: fillColor ?? el.fillColor,
        outlineColor: outlineColor ?? el.outlineColor,
        effectStyle: effectStyle ?? el.effectStyle,
        verticalAlignment: verticalAlignment ?? el.verticalAlignment,
        textColumns: textColumns ?? el.textColumns,
      );
    }).toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updated);
    state = state.copyWith(slides: currentList);
  }

  /// Turn an existing text box into an editable SmartArt process.
  void convertElementToSmartArt(
    int slideIndex,
    String elementId,
    List<String> steps,
  ) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    _recordHistory();
    final slide = state.slides[slideIndex];
    final updated = slide.elements.map((el) {
      if (el.id != elementId) return el;
      return el.copyWith(
        type: SlideElementType.smartart,
        text: 'Process',
        smartArtSteps: steps.isEmpty
            ? const ['Start', 'Process', 'Finish']
            : steps,
      );
    }).toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updated);
    state = state.copyWith(slides: currentList);
  }

  SlideElement? getElement(int slideIndex, String? elementId) {
    if (elementId == null ||
        slideIndex < 0 ||
        slideIndex >= state.slides.length) {
      return null;
    }
    final slide = state.slides[slideIndex];
    try {
      return slide.elements.firstWhere((e) => e.id == elementId);
    } catch (_) {
      return null;
    }
  }
}

final presentationControllerProvider =
    NotifierProvider<PresentationController, Presentation>(
      PresentationController.new,
    );

