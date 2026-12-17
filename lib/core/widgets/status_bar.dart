import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

enum ActiveViewMode { normal, slideSorter, readingView, slideShow }

class AppStatusBar extends StatelessWidget {
  final int currentSlide;
  final int totalSlides;
  final String themeName;
  final ActiveViewMode viewMode;
  final ValueChanged<ActiveViewMode>? onViewModeChanged;
  final double zoomPercent;
  final bool isFitToWindow;
  final double fitZoomPercent;
  final ValueChanged<double>? onZoomChanged;
  final VoidCallback? onFitPressed;

  const AppStatusBar({
    super.key,
    this.currentSlide = 1,
    this.totalSlides = 1,
    this.themeName = 'Office Theme',
    this.viewMode = ActiveViewMode.normal,
    this.onViewModeChanged,
    this.zoomPercent = 100.0,
    this.isFitToWindow = false,
    this.fitZoomPercent = 100.0,
    this.onZoomChanged,
    this.onFitPressed,
  });

  @override
  Widget build(BuildContext context) {
    // Fit mode has its own measured scale; manual zoom uses the slider value.
    final double shownZoom = isFitToWindow ? fitZoomPercent : zoomPercent;

    return Container(
      height: 26,
      decoration: const BoxDecoration(
        color: AppColors.statusBar,
        border: Border(top: BorderSide(color: AppColors.border, width: 1.0)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          // Left status items
          Text(
            'Slide $currentSlide of $totalSlides',
            style: AppTextStyles.caption,
          ),
          const SizedBox(width: 8),
          const Text('•', style: TextStyle(color: AppColors.textTertiary)),
          const SizedBox(width: 8),
          Text(themeName, style: AppTextStyles.caption),
          const SizedBox(width: 8),
          const Text('•', style: TextStyle(color: AppColors.textTertiary)),
          const SizedBox(width: 8),
          const Text('English (United States)', style: AppTextStyles.caption),
          const Spacer(),

          // View buttons
          _ViewModeButton(
            icon: Icons.splitscreen_outlined,
            tooltip: 'Normal View',
            isActive: viewMode == ActiveViewMode.normal,
            onPressed: () => onViewModeChanged?.call(ActiveViewMode.normal),
          ),
          _ViewModeButton(
            icon: Icons.grid_view_outlined,
            tooltip: 'Slide Sorter',
            isActive: viewMode == ActiveViewMode.slideSorter,
            onPressed: () =>
                onViewModeChanged?.call(ActiveViewMode.slideSorter),
          ),
          _ViewModeButton(
            icon: Icons.menu_book_outlined,
            tooltip: 'Reading View',
            isActive: viewMode == ActiveViewMode.readingView,
            onPressed: () =>
                onViewModeChanged?.call(ActiveViewMode.readingView),
          ),
          _ViewModeButton(
            icon: Icons.slideshow_outlined,
            tooltip: 'Slide Show (F5)',
            isActive: viewMode == ActiveViewMode.slideShow,
            onPressed: () => onViewModeChanged?.call(ActiveViewMode.slideShow),
          ),

          const SizedBox(width: 6),
          const VerticalDivider(
            width: 1,
            indent: 5,
            endIndent: 5,
            color: AppColors.borderStrong,
          ),
          const SizedBox(width: 6),

          // Zoom out
          _ZoomButton(
            icon: Icons.remove,
            tooltip: 'Zoom out',
            onPressed: onZoomChanged == null
                ? null
                : () => onZoomChanged!((shownZoom - 10).clamp(20.0, 200.0)),
          ),

          // Slider
          SizedBox(
            width: 84,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 9),
                activeTrackColor: AppColors.textSecondary,
                inactiveTrackColor: AppColors.borderStrong,
                thumbColor: AppColors.textSecondary,
                overlayColor: AppColors.surfaceAlt,
              ),
              child: Slider(
                value: shownZoom.clamp(20.0, 200.0),
                min: 20,
                max: 200,
                onChanged: (val) => onZoomChanged?.call(val.roundToDouble()),
              ),
            ),
          ),

          // Zoom in
          _ZoomButton(
            icon: Icons.add,
            tooltip: 'Zoom in',
            onPressed: onZoomChanged == null
                ? null
                : () => onZoomChanged!((shownZoom + 10).clamp(20.0, 200.0)),
          ),

          const SizedBox(width: 4),
          SizedBox(
            width: 38,
            child: Text(
              '${shownZoom.round()}%',
              textAlign: TextAlign.right,
              style: AppTextStyles.caption,
            ),
          ),
          const SizedBox(width: 6),

          // Fit button
          SizedBox(
            width: 22,
            height: 22,
            child: Tooltip(
              message: 'Fit slide to current window',
              child: InkWell(
                onTap: onFitPressed,
                borderRadius: BorderRadius.circular(3),
                hoverColor: AppColors.surfaceAlt,
                child: const Icon(
                  Icons.fit_screen_outlined,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewModeButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool isActive;
  final VoidCallback? onPressed;

  const _ViewModeButton({
    required this.icon,
    required this.tooltip,
    required this.isActive,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 24,
        height: 22,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(3),
          hoverColor: AppColors.surfaceAlt,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 1.0),
            decoration: BoxDecoration(
              color: isActive ? AppColors.accentTint : Colors.transparent,
              borderRadius: BorderRadius.circular(3),
            ),
            child: Icon(
              icon,
              size: 14,
              color: isActive ? AppColors.accent : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _ZoomButton({
    required this.icon,
    required this.tooltip,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 22,
        height: 22,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(3),
          hoverColor: AppColors.surfaceAlt,
          child: Icon(
            icon,
            size: 14,
            color: onPressed == null
                ? AppColors.disabled
                : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
