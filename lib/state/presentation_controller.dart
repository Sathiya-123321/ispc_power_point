import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/presentation.dart';
import '../data/models/slide.dart';
import '../data/models/slide_element.dart';

class PresentationController extends Notifier<Presentation> {
  final List<Presentation> _undoStack = [];
  final List<Presentation> _redoStack = [];

  @override
  Presentation build() {
    const uuid = Uuid();
    final firstSlide = Slide.createDefault(index: 1, layout: SlideLayoutType.titleSlide);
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

  void addSlide({SlideLayoutType layout = SlideLayoutType.titleAndContent, int? insertAfterIndex}) {
    _recordHistory();
    final newSlide = Slide.createDefault(
      index: (insertAfterIndex ?? state.slides.length) + 1,
      layout: layout,
    );
    final currentList = List<Slide>.from(state.slides);
    final indexToInsert = insertAfterIndex != null && insertAfterIndex < currentList.length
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
    final duplicated = target.copyWith(
      id: uuid.v4(),
      index: slideIndex + 2,
    );
    final currentList = List<Slide>.from(state.slides);
    currentList.insert(slideIndex + 1, duplicated);
    for (int i = 0; i < currentList.length; i++) {
      currentList[i] = currentList[i].copyWith(index: i + 1);
    }
    state = state.copyWith(slides: currentList);
  }

  void deleteSlide(int slideIndex) {
    if (state.slides.length <= 1 || slideIndex < 0 || slideIndex >= state.slides.length) return;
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
    final updated = Slide.createDefault(index: target.index, layout: layout).copyWith(
      id: target.id,
      notes: target.notes,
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

  void updateElementBounds(int slideIndex, String elementId, {double? x, double? y, double? width, double? height, double? rotation}) {
    if (slideIndex < 0 || slideIndex >= state.slides.length) return;
    final slide = state.slides[slideIndex];
    final updatedElements = slide.elements.map((el) {
      if (el.id == elementId) {
        return el.copyWith(
          x: x ?? el.x,
          y: y ?? el.y,
          width: width ?? el.width,
          height: height ?? el.height,
          rotation: rotation ?? el.rotation,
        );
      }
      return el;
    }).toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updatedElements);
    state = state.copyWith(slides: currentList);
  }

  void updateElementFormatting(int slideIndex, String elementId, {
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
    final updatedElements = slide.elements.where((el) => el.id != elementId).toList();
    final currentList = List<Slide>.from(state.slides);
    currentList[slideIndex] = slide.copyWith(elements: updatedElements);
    state = state.copyWith(slides: currentList);
  }

  SlideElement? getElement(int slideIndex, String? elementId) {
    if (elementId == null || slideIndex < 0 || slideIndex >= state.slides.length) return null;
    final slide = state.slides[slideIndex];
    try {
      return slide.elements.firstWhere((e) => e.id == elementId);
    } catch (_) {
      return null;
    }
  }
}

final presentationControllerProvider =
    NotifierProvider<PresentationController, Presentation>(PresentationController.new);
