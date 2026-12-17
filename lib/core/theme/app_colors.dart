import 'package:flutter/material.dart';

/// Microsoft 365 / Fluent colour tokens used across the editor chrome.
///
/// Legacy names are kept so existing widgets keep compiling while every
/// surface resolves to the current light-theme palette.
class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------------
  // Base neutrals (Microsoft 365 light theme)
  // ---------------------------------------------------------------------------
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF8F7F6);
  static const Color surfaceAlt = Color(0xFFF3F2F1);
  static const Color backdrop = Color(0xFFEDEBE9);
  static const Color workspace = Color(0xFFF3F2F1);

  static const Color border = Color(0xFFE1DFDD);
  static const Color borderStrong = Color(0xFFD2D0CE);
  static const Color divider = Color(0xFFEDEBE9);

  static const Color text = Color(0xFF201F1E);
  static const Color textSecondary = Color(0xFF605E5C);
  static const Color textTertiary = Color(0xFF8A8886);
  static const Color disabled = Color(0xFFA19F9D);

  // ---------------------------------------------------------------------------
  // PowerPoint brand accent
  // ---------------------------------------------------------------------------
  static const Color accent = Color(0xFFC43E1C);
  static const Color accentHover = Color(0xFFA93318);
  static const Color accentPressed = Color(0xFF8F2B14);
  static const Color accentTint = Color(0xFFFBEAE5);
  static const Color accentTintStrong = Color(0xFFF6D5CB);
  static const Color accentBorder = Color(0xFFEBC2B6);

  // ---------------------------------------------------------------------------
  // Ribbon & shell aliases (legacy names)
  // ---------------------------------------------------------------------------
  static const Color tabRow = surfaceMuted;
  static const Color activeTab = surface;
  static const Color tabBorder = border;
  static const Color ribbon = surface;

  static const Color lightTabRow = surfaceMuted;
  static const Color lightTabActive = surface;
  static const Color lightTabBorder = border;
  static const Color lightRibbon = surface;
  static const Color lightHover = surfaceAlt;
  static const Color lightSelected = border;
  static const Color lightBorder = border;
  static const Color lightText = text;

  static bool usesLightRibbon(String tab) => true;

  // Group boxes
  static const Color groupBoxFill = surface;
  static const Color groupBoxBorder = border;
  static const Color groupLabelStrip = surface;
  static const Color groupNameText = textSecondary;

  // Workspace (flat neutral in the current Office canvas)
  static const Color workspaceGradientStart = workspace;
  static const Color workspaceGradientEnd = workspace;

  // Status bar
  static const Color statusBar = surfaceMuted;

  // Interaction states
  static const Color hover = surfaceAlt;
  static const Color hoverBorder = border;
  static const Color selectedOrange = accent;
  static const Color selectedFill = accentTint;

  // Brand / primary action / logo
  static const Color mainButton = accent;
  static const Color logo = accent;
  static const Color pressed = accentPressed;
}
