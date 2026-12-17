import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import 'animation_effect.dart';
import 'comment.dart';
import 'ink_stroke.dart';
import 'slide_element.dart';
import 'slide_recording.dart';
import 'transition_effect.dart';

enum SlideLayoutType { titleSlide, titleAndContent, blank }

class Slide {
  final String id;
  final int index;
  final SlideLayoutType layout;
  final List<SlideElement> elements;
  final String notes;
  final Color? backgroundColor;

  /// Transition and advance settings for this slide.
  final TransitionEffect transition;

  /// Ordered object-animation sequence for this slide. The order is the
  /// sequence shown in the Animation Pane and used by Slide Show.
  final List<AnimationEffect> animations;
  final bool isHidden;

  /// Rehearsed Slide Show timing for this slide, in milliseconds.
  final int? rehearsedDurationMs;

  /// Narration, webcam clips and timing captured in the Record workspace.
  final SlideRecording? recording;

  /// Review comments attached to this slide.
  final List<Comment> comments;

  /// Pen/highlighter annotations drawn during Slide Show and kept with the
  /// slide. Review → Hide Ink hides them without deleting the stroke data.
  final List<InkStroke> inkStrokes;

  const Slide({
    required this.id,
    required this.index,
    this.layout = SlideLayoutType.titleSlide,
    this.elements = const [],
    this.notes = '',
    this.backgroundColor,
    this.transition = const TransitionEffect(),
    this.animations = const [],
    this.isHidden = false,
    this.rehearsedDurationMs,
    this.recording,
    this.comments = const [],
    this.inkStrokes = const [],
  });

  bool get hasRecording => recording?.hasMedia == true;

  Slide copyWith({
    String? id,
    int? index,
    SlideLayoutType? layout,
    List<SlideElement>? elements,
    String? notes,
    Color? backgroundColor,
    bool clearBackgroundColor = false,
    TransitionEffect? transition,
    List<AnimationEffect>? animations,
    bool? isHidden,
    int? rehearsedDurationMs,
    bool clearRehearsedDuration = false,
    SlideRecording? recording,
    bool clearRecording = false,
    List<Comment>? comments,
    List<InkStroke>? inkStrokes,
  }) {
    return Slide(
      id: id ?? this.id,
      index: index ?? this.index,
      layout: layout ?? this.layout,
      elements: elements ?? this.elements,
      notes: notes ?? this.notes,
      backgroundColor: clearBackgroundColor
          ? null
          : backgroundColor ?? this.backgroundColor,
      transition: transition ?? this.transition,
      animations: animations ?? this.animations,
      isHidden: isHidden ?? this.isHidden,
      rehearsedDurationMs: clearRehearsedDuration
          ? null
          : rehearsedDurationMs ?? this.rehearsedDurationMs,
      recording: clearRecording ? null : recording ?? this.recording,
      comments: comments ?? this.comments,
      inkStrokes: inkStrokes ?? this.inkStrokes,
    );
  }

  static Slide createDefault({
    required int index,
    SlideLayoutType layout = SlideLayoutType.titleSlide,
  }) {
    const uuid = Uuid();
    final List<SlideElement> defaultElements = [];

    if (layout == SlideLayoutType.titleSlide) {
      defaultElements.add(
        SlideElement(
          id: uuid.v4(),
          type: SlideElementType.text,
          x: 60,
          y: 130,
          width: 680,
          height: 100,
          text: '',
          fontSize: 44,
          isBold: true,
          isPlaceholder: true,
          placeholderHint: 'Click to add title',
        ),
      );
      defaultElements.add(
        SlideElement(
          id: uuid.v4(),
          type: SlideElementType.text,
          x: 120,
          y: 260,
          width: 560,
          height: 70,
          text: '',
          fontSize: 32,
          isPlaceholder: true,
          placeholderHint: 'Click to add subtitle',
        ),
      );
    } else if (layout == SlideLayoutType.titleAndContent) {
      defaultElements.add(
        SlideElement(
          id: uuid.v4(),
          type: SlideElementType.text,
          x: 50,
          y: 40,
          width: 700,
          height: 60,
          text: '',
          fontSize: 38,
          isBold: true,
          isPlaceholder: true,
          placeholderHint: 'Click to add title',
        ),
      );
      defaultElements.add(
        SlideElement(
          id: uuid.v4(),
          type: SlideElementType.text,
          x: 50,
          y: 120,
          width: 700,
          height: 380,
          text: '',
          fontSize: 22,
          isPlaceholder: true,
          placeholderHint: 'Click to add text',
        ),
      );
    }

    return Slide(
      id: uuid.v4(),
      index: index,
      layout: layout,
      elements: defaultElements,
      notes: '',
    );
  }
}
