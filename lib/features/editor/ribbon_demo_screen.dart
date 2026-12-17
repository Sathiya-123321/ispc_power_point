import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/ribbon_group_box.dart';
import '../../core/widgets/ribbon_large_button.dart';
import '../../core/widgets/ribbon_small_button.dart';
import '../../core/widgets/ribbon_dropdown.dart';
import '../../core/widgets/gallery_strip.dart';
import '../../core/widgets/status_bar.dart';
import '../../core/widgets/app_dialog.dart';

class RibbonDemoScreen extends StatefulWidget {
  const RibbonDemoScreen({super.key});

  @override
  State<RibbonDemoScreen> createState() => _RibbonDemoScreenState();
}

class _RibbonDemoScreenState extends State<RibbonDemoScreen> {
  bool _largeToggled = true;
  bool _smallToggled = true;
  String _selectedFont = 'Calibri';
  String _selectedGalleryItem = '1';
  ActiveViewMode _viewMode = ActiveViewMode.normal;
  double _zoomPercent = 66.0;

  void _showTestDialog() {
    showDialog(
      context: context,
      builder: (context) => AppDialog(
        title: 'Format Shape',
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This is an example dialog matching the Microsoft Office specifications:',
            ),
            SizedBox(height: 8),
            Text(
              '• Centered white dialog\n• 1 px #8DB2E3 border\n• Soft shadow elevation\n• Title bar and close X button',
            ),
          ],
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(fontFamily: 'Segoe UI'),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.mainButton,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK', style: TextStyle(fontFamily: 'Segoe UI')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.activeTab,
      body: Column(
        children: [
          // Simulated Window Title Bar
          Container(
            height: 38,
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: AppColors.mainButton,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Center(
                    child: Text(
                      'P',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'ISPC POWER POINT - Ribbon Widgets Interactive Gallery',
                  style: TextStyle(
                    fontFamily: 'Segoe UI',
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          // Ribbon Tabs Row
          Container(
            height: 32,
            color: AppColors.tabRow,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                _buildTab('File', false),
                _buildTab('Home', true),
                _buildTab('Insert', false),
                _buildTab('Design', false),
                _buildTab('Animations', false),
                _buildTab('Slide Show', false),
                _buildTab('Review', false),
                _buildTab('View', false),
              ],
            ),
          ),

          // Ribbon Toolbar (Height 128)
          Container(
            height: 128,
            color: AppColors.ribbon,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 1. Clipboard Group
                  RibbonGroupBox(
                    title: 'Clipboard',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RibbonLargeButton(
                          label: 'Paste',
                          svgPath: 'assets/icons/paste.svg',
                          hasDropdown: true,
                          onPressed: () {},
                        ),
                        const SizedBox(width: 4),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RibbonSmallButton(
                              label: 'Cut',
                              svgPath: 'assets/icons/cut.svg',
                              onPressed: () {},
                            ),
                            RibbonSmallButton(
                              label: 'Copy',
                              svgPath: 'assets/icons/copy.svg',
                              onPressed: () {},
                            ),
                            RibbonSmallButton(
                              label: 'Format Painter',
                              svgPath: 'assets/icons/format_painter.svg',
                              isToggled: true,
                              onPressed: () {},
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // 2. Slides Group
                  RibbonGroupBox(
                    title: 'Slides',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RibbonLargeButton(
                          label: 'New Slide',
                          svgPath: 'assets/icons/new_slide.svg',
                          hasDropdown: true,
                          onPressed: () {},
                        ),
                        const SizedBox(width: 4),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RibbonSmallButton(
                              label: 'Layout',
                              svgPath: 'assets/icons/layout.svg',
                              hasDropdown: true,
                              onPressed: () {},
                            ),
                            RibbonSmallButton(
                              label: 'Reset',
                              icon: Icons.refresh,
                              onPressed: () {},
                            ),
                            RibbonSmallButton(
                              label: 'Section',
                              icon: Icons.folder_open,
                              hasDropdown: true,
                              onPressed: () {},
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // 3. Font Group
                  RibbonGroupBox(
                    title: 'Font',
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            RibbonDropdown<String>(
                              value: _selectedFont,
                              items: const [
                                DropdownMenuItem(
                                  value: 'Calibri',
                                  child: Text('Calibri'),
                                ),
                                DropdownMenuItem(
                                  value: 'Segoe UI',
                                  child: Text('Segoe UI'),
                                ),
                                DropdownMenuItem(
                                  value: 'Arial',
                                  child: Text('Arial'),
                                ),
                                DropdownMenuItem(
                                  value: 'Times New Roman',
                                  child: Text('Times New Roman'),
                                ),
                              ],
                              onChanged: (v) => setState(
                                () => _selectedFont = v ?? 'Calibri',
                              ),
                              width: 110,
                            ),
                            const SizedBox(width: 4),
                            RibbonDropdown<int>(
                              value: 24,
                              items: const [
                                DropdownMenuItem(value: 18, child: Text('18')),
                                DropdownMenuItem(value: 24, child: Text('24')),
                                DropdownMenuItem(value: 32, child: Text('32')),
                                DropdownMenuItem(value: 44, child: Text('44')),
                              ],
                              onChanged: (_) {},
                              width: 52,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            RibbonSmallButton(
                              label: 'B',
                              icon: Icons.format_bold,
                              isToggled: true,
                              onPressed: () {},
                            ),
                            RibbonSmallButton(
                              label: 'I',
                              icon: Icons.format_italic,
                              onPressed: () {},
                            ),
                            RibbonSmallButton(
                              label: 'U',
                              icon: Icons.format_underlined,
                              onPressed: () {},
                            ),
                            RibbonSmallButton(
                              label: 'A',
                              icon: Icons.format_color_text,
                              onPressed: () {},
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // 4. Drawing / Gallery Strip Group
                  RibbonGroupBox(
                    title: 'Quick Styles',
                    child: GalleryStrip(
                      selectedId: _selectedGalleryItem,
                      onSelected: (id) =>
                          setState(() => _selectedGalleryItem = id),
                      items: [
                        _buildGalleryTile(
                          '1',
                          const Color(0xFFD24726),
                          'Accent 1',
                        ),
                        _buildGalleryTile(
                          '2',
                          const Color(0xFF2B579A),
                          'Blue fill',
                        ),
                        _buildGalleryTile(
                          '3',
                          const Color(0xFF107C41),
                          'Green fill',
                        ),
                        _buildGalleryTile(
                          '4',
                          const Color(0xFF742774),
                          'Purple fill',
                        ),
                        _buildGalleryTile(
                          '5',
                          const Color(0xFFE38800),
                          'Orange fill',
                        ),
                        _buildGalleryTile(
                          '6',
                          const Color(0xFF555555),
                          'Grey fill',
                        ),
                      ],
                    ),
                  ),

                  // 5. State Test Sandbox Group
                  RibbonGroupBox(
                    title: 'Button States',
                    child: Row(
                      children: [
                        RibbonLargeButton(
                          label: 'Normal',
                          icon: Icons.check_circle_outline,
                          onPressed: () {},
                        ),
                        RibbonLargeButton(
                          label: 'Toggled',
                          icon: Icons.toggle_on,
                          isToggled: _largeToggled,
                          onPressed: () =>
                              setState(() => _largeToggled = !_largeToggled),
                        ),
                        const RibbonLargeButton(
                          label: 'Disabled',
                          icon: Icons.block,
                          isEnabled: false,
                        ),
                        const SizedBox(width: 6),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RibbonSmallButton(
                              label: 'Normal small',
                              icon: Icons.star_border,
                              onPressed: () {},
                            ),
                            RibbonSmallButton(
                              label: 'Toggled small',
                              icon: Icons.star,
                              isToggled: _smallToggled,
                              onPressed: () => setState(
                                () => _smallToggled = !_smallToggled,
                              ),
                            ),
                            const RibbonSmallButton(
                              label: 'Disabled small',
                              icon: Icons.star_border,
                              isEnabled: false,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // 6. Dialog launcher
                  RibbonGroupBox(
                    title: 'Dialogs',
                    child: Center(
                      child: RibbonLargeButton(
                        label: 'Open Dialog',
                        icon: Icons.open_in_new,
                        onPressed: _showTestDialog,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Workspace gradient canvas preview
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.workspaceGradientStart,
                    AppColors.workspaceGradientEnd,
                  ],
                ),
              ),
              child: Center(
                child: Container(
                  width: 580,
                  height: 330,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(2.0),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'ISPC POWER POINT',
                        style: TextStyle(
                          fontFamily: 'Calibri',
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Ribbon widgets matching design/05_home.html specifications',
                        style: TextStyle(
                          fontFamily: 'Segoe UI',
                          fontSize: 14,
                          color: Color(0xFF666666),
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.mainButton,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                        onPressed: _showTestDialog,
                        icon: const Icon(Icons.palette_outlined, size: 18),
                        label: const Text('Test Office AppDialog'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Status bar at the bottom
          AppStatusBar(
            currentSlide: 1,
            totalSlides: 1,
            themeName: 'Office Theme',
            viewMode: _viewMode,
            onViewModeChanged: (v) => setState(() => _viewMode = v),
            zoomPercent: _zoomPercent,
            onZoomChanged: (z) => setState(() => _zoomPercent = z),
            onFitPressed: () => setState(() => _zoomPercent = 100.0),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(String title, bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: isActive ? AppColors.activeTab : Colors.transparent,
        border: isActive
            ? const Border(
                top: BorderSide(color: AppColors.tabBorder, width: 1),
                left: BorderSide(color: AppColors.tabBorder, width: 1),
                right: BorderSide(color: AppColors.tabBorder, width: 1),
              )
            : null,
        borderRadius: isActive
            ? const BorderRadius.vertical(top: Radius.circular(3))
            : null,
      ),
      child: Text(
        title,
        style: TextStyle(
          fontFamily: 'Segoe UI',
          fontSize: 12,
          fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
          color: isActive ? AppColors.mainButton : AppColors.text,
        ),
      ),
    );
  }

  GalleryStripItem _buildGalleryTile(String id, Color color, String label) {
    return GalleryStripItem(
      id: id,
      tooltip: label,
      child: Container(
        width: 48,
        height: 60,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2.0),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.article_outlined, color: Colors.white, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 8,
                color: Colors.white,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
