import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';

class HomeHubScreen extends StatefulWidget {
  const HomeHubScreen({super.key});

  @override
  State<HomeHubScreen> createState() => _HomeHubScreenState();
}

class _HomeHubScreenState extends State<HomeHubScreen> {
  final List<Map<String, String>> _recentFiles = [
    {
      'name': 'Presentation1.pptx',
      'modified': 'Just now',
      'size': '1.2 MB',
      'status': 'Saved locally',
    },
    {
      'name': 'Quarterly_Business_Review.pptx',
      'modified': 'Yesterday, 4:15 PM',
      'size': '4.8 MB',
      'status': 'Synced',
    },
    {
      'name': 'Science_Project_Solar_System.pptx',
      'modified': 'Oct 21, 2026',
      'size': '2.1 MB',
      'status': 'Offline deck',
    },
    {
      'name': 'Executive_Summary_Pitch.pptx',
      'modified': 'Oct 19, 2026',
      'size': '3.4 MB',
      'status': 'Synced',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Row(
        children: [
          // Left Navigation Strip
          Container(
            width: 240,
            color: const Color(0xFFF3F3F3),
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.mainButton,
                        borderRadius: BorderRadius.circular(6.0),
                      ),
                      child: const Center(
                        child: Text(
                          'P',
                          style: TextStyle(fontFamily: 'Segoe UI', color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'ISPC POWER POINT',
                      style: TextStyle(fontFamily: 'Segoe UI', fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                _buildNavItem(Icons.home, 'Home', true, () {}),
                _buildNavItem(Icons.add_box_outlined, 'New', false, () => context.go('/new-presentation')),
                _buildNavItem(Icons.folder_open, 'Open', false, () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Opening file picker (Ctrl+O)...'), duration: Duration(milliseconds: 900)),
                  );
                }),
                _buildNavItem(Icons.style_outlined, 'Templates', false, () => context.go('/template-gallery')),
                const Spacer(),
                _buildNavItem(Icons.settings, 'Settings', false, () => context.go('/settings')),
              ],
            ),
          ),

          // Main Hub Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(36.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Good afternoon',
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Quick start cards
                  Row(
                    children: [
                      _buildQuickActionCard(
                        title: 'Blank Presentation',
                        subtitle: 'Start from scratch with 4:3 or 16:9',
                        icon: Icons.aspect_ratio,
                        onTap: () => context.go('/editor'),
                      ),
                      const SizedBox(width: 16),
                      _buildQuickActionCard(
                        title: 'New Presentation Wizard',
                        subtitle: 'Choose name, size, orientation & theme',
                        icon: Icons.add_to_photos_outlined,
                        onTap: () => context.go('/new-presentation'),
                      ),
                      const SizedBox(width: 16),
                      _buildQuickActionCard(
                        title: 'Template Gallery',
                        subtitle: 'Explore 8+ built-in presentation decks',
                        icon: Icons.palette_outlined,
                        onTap: () => context.go('/template-gallery'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 36),
                  const Text(
                    'Recent Presentations',
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Recent Files Table
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE5E5E5)),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: ListView.separated(
                        itemCount: _recentFiles.length,
                        separatorBuilder: (_, x) => const Divider(height: 1, color: Color(0xFFEBEBEB)),
                        itemBuilder: (context, index) {
                          final file = _recentFiles[index];
                          return ListTile(
                            dense: true,
                            leading: const Icon(Icons.slideshow, color: AppColors.mainButton, size: 24),
                            title: Text(file['name']!, style: const TextStyle(fontFamily: 'Segoe UI', fontWeight: FontWeight.w600, fontSize: 13)),
                            subtitle: Text('Modified: ${file['modified']} • ${file['size']} • ${file['status']}', style: const TextStyle(fontSize: 11)),
                            trailing: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.tabRow,
                                foregroundColor: AppColors.text,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              ),
                              onPressed: () => context.go('/editor'),
                              child: const Text('Open Deck', style: TextStyle(fontFamily: 'Segoe UI', fontSize: 11)),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String title, bool isActive, VoidCallback onTap) {
    return ListTile(
      dense: true,
      leading: Icon(icon, color: isActive ? AppColors.mainButton : const Color(0xFF555555), size: 20),
      title: Text(
        title,
        style: TextStyle(
          fontFamily: 'Segoe UI',
          fontSize: 13,
          fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
          color: isActive ? AppColors.mainButton : AppColors.text,
        ),
      ),
      selected: isActive,
      selectedTileColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      onTap: onTap,
    );
  }

  Widget _buildQuickActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          height: 110,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFAFAFA),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFE5E5E5)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFDE8E1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(icon, color: AppColors.mainButton, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontFamily: 'Segoe UI', fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(fontFamily: 'Segoe UI', color: Color(0xFF666666), fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
