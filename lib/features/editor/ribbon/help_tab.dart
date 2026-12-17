import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ribbon_group_box.dart';
import '../../../core/widgets/ribbon_large_button.dart';

class HelpTab extends StatelessWidget {
  const HelpTab({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 128,
      color: AppColors.ribbon,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Align(
        alignment: Alignment.centerLeft,
        child: RibbonGroupBox(
          title: 'Help',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RibbonLargeButton(
                icon: Icons.help_outline,
                label: 'Help',
                lightStyle: true,
                onPressed: () => _showHelpDialog(context),
              ),
              RibbonLargeButton(
                icon: Icons.support_agent_outlined,
                label: 'Contact\nSupport',
                lightStyle: true,
                onPressed: () => _openLink(
                  context,
                  'https://support.microsoft.com/contactus',
                ),
              ),
              RibbonLargeButton(
                icon: Icons.feedback_outlined,
                label: 'Feedback',
                lightStyle: true,
                onPressed: () => _showFeedbackDialog(context),
              ),
              RibbonLargeButton(
                icon: Icons.school_outlined,
                label: 'Show\nTraining',
                lightStyle: true,
                onPressed: () => _openLink(
                  context,
                  'https://support.microsoft.com/en-us/training',
                ),
              ),
              RibbonLargeButton(
                icon: Icons.new_releases_outlined,
                label: "What's New",
                lightStyle: true,
                onPressed: () => _openLink(
                  context,
                  'https://www.microsoft.com/en-us/microsoft-365/blog/',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openLink(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to open the link')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to open the link')),
        );
      }
    }
  }

  void _showHelpDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('PowerPoint Help'),
        content: const SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Keyboard Shortcuts',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 12),
              Text('F5 - Start Slide Show from Beginning'),
              SizedBox(height: 8),
              Text('Shift + F5 - Start from Current Slide'),
              SizedBox(height: 8),
              Text('Ctrl + S - Save Presentation'),
              SizedBox(height: 8),
              Text('Ctrl + Z / Ctrl + Y - Undo / Redo'),
              SizedBox(height: 8),
              Text('Ctrl + C / Ctrl + V - Copy / Paste'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _showFeedbackDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send Feedback'),
        content: SizedBox(
          width: 380,
          child: TextField(
            controller: controller,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'Share your suggestions or feedback...',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final feedback = controller.text.trim();
              if (feedback.isEmpty) return;
              await Clipboard.setData(ClipboardData(text: feedback));
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Feedback copied. You can now share it.'),
                  ),
                );
              }
            },
            child: const Text('Copy Feedback'),
          ),
        ],
      ),
    );
    controller.dispose();
  }
}
