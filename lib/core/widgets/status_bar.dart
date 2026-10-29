import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum ActiveViewMode { normal, slideSorter, readingView, slideShow }

class AppStatusBar extends StatelessWidget {
  final int currentSlide;
  final int totalSlides;
  final String themeName;
  final ActiveViewMode viewMode;
  final ValueChanged<ActiveViewMode>? onViewModeChanged;
  final double zoomPercent;
  final ValueChanged<double>? onZoomChanged;
  final VoidCallback? onFitPressed;

  const AppStatusBar({
    super.key,
    this.currentSlide = 1,
    this.totalSlides = 1,
    this.themeName = 'Office Theme',
    this.viewMode = ActiveViewMode.normal,
    this.onViewModeChanged,
    this.zoomPercent = 66.0,
    this.onZoomChanged,
    this.onFitPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      color: AppColors.statusBar,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          // Left status items
          Text(
            'Slide $currentSlide of $totalSlides',
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 11,
              color: AppColors.text,
            ),
          ),
          const SizedBox(width: 8),
          const Text('•', style: TextStyle(color: Color(0xFF7A9BB8))),
          const SizedBox(width: 8),
          Text(
            themeName,
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 11,
              color: AppColors.text,
            ),
          ),
          const SizedBox(width: 8),
          const Text('•', style: TextStyle(color: Color(0xFF7A9BB8))),
          const SizedBox(width: 8),
          const Text(
            'English (United States)',
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 11,
              color: AppColors.text,
            ),
          ),
          const Spacer(),

          // 3-4 View buttons
          _ViewModeButton(
            icon: Icons.splitscreen,
            tooltip: 'Normal View',
            isActive: viewMode == ActiveViewMode.normal,
            onPressed: () => onViewModeChanged?.call(ActiveViewMode.normal),
          ),
          _ViewModeButton(
            icon: Icons.grid_view_sharp,
            tooltip: 'Slide Sorter',
            isActive: viewMode == ActiveViewMode.slideSorter,
            onPressed: () => onViewModeChanged?.call(ActiveViewMode.slideSorter),
          ),
          _ViewModeButton(
            icon: Icons.menu_book,
            tooltip: 'Reading View',
            isActive: viewMode == ActiveViewMode.readingView,
            onPressed: () => onViewModeChanged?.call(ActiveViewMode.readingView),
          ),
          _ViewModeButton(
            icon: Icons.slideshow,
            tooltip: 'Slide Show (F5)',
            isActive: viewMode == ActiveViewMode.slideShow,
            onPressed: () => onViewModeChanged?.call(ActiveViewMode.slideShow),
          ),

          const SizedBox(width: 8),
          const VerticalDivider(width: 1, indent: 4, endIndent: 4, color: AppColors.tabBorder),
          const SizedBox(width: 8),

          // Zoom minus
          InkWell(
            onTap: () {
              if (onZoomChanged != null) {
                onZoomChanged!((zoomPercent - 10).clamp(20.0, 200.0));
              }
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                '−',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text),
              ),
            ),
          ),

          // Slider
          SizedBox(
            width: 80,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 8),
                activeTrackColor: AppColors.text,
                inactiveTrackColor: AppColors.tabBorder,
                thumbColor: AppColors.text,
              ),
              child: Slider(
                value: zoomPercent.clamp(20.0, 200.0),
                min: 20,
                max: 200,
                onChanged: (val) => onZoomChanged?.call(val.roundToDouble()),
              ),
            ),
          ),

          // Zoom plus
          InkWell(
            onTap: () {
              if (onZoomChanged != null) {
                onZoomChanged!((zoomPercent + 10).clamp(20.0, 200.0));
              }
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                '+',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text),
              ),
            ),
          ),

          const SizedBox(width: 4),
          SizedBox(
            width: 38,
            child: Text(
              '${zoomPercent.round()}%',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 11,
                color: AppColors.text,
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Fit button
          InkWell(
            onTap: onFitPressed,
            child: const Tooltip(
              message: 'Fit slide to current window',
              child: Padding(
                padding: EdgeInsets.all(2.0),
                child: Icon(Icons.fit_screen_outlined, size: 14, color: AppColors.text),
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
      child: InkWell(
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.all(2.0),
          margin: const EdgeInsets.symmetric(horizontal: 1.0),
          decoration: BoxDecoration(
            color: isActive ? AppColors.activeTab : Colors.transparent,
            border: Border.all(
              color: isActive ? AppColors.tabBorder : Colors.transparent,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Icon(
            icon,
            size: 13,
            color: isActive ? AppColors.mainButton : AppColors.text,
          ),
        ),
      ),
    );
  }
}
