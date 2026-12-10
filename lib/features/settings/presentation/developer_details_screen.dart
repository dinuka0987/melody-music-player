import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/services/device_music.dart';
import '../../../shared/widgets/melody_icons.dart';
import 'settings_controls.dart';

class DeveloperDetailsScreen extends StatelessWidget {
  const DeveloperDetailsScreen({super.key});

  static const name = 'Dinuka Dilshan';
  static const email = 'dinukadilshan1009@gmail.com';

  Future<void> _copyEmail(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: email));
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Email address copied')));
    }
  }

  Future<void> _compose(BuildContext context, {required bool feedback}) async {
    var opened = false;
    try {
      opened = await DeviceMusic().contactDeveloper(feedback: feedback);
    } on PlatformException {
      opened = false;
    } on MissingPluginException {
      opened = false;
    }
    if (!context.mounted || opened) return;
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Unable to open email'),
        content: const SelectableText(
          'Use an email app to reach $name at:\n\n$email',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialog);
              await _copyEmail(context);
            },
            child: const Text('Copy email'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SettingsPage(
      title: 'Developer details',
      children: [
        SettingsGroup(
          title: 'Developer',
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    name,
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Developer of Melody',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Email',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const SelectableText(
                    email,
                    style: TextStyle(fontSize: 14, height: 1.5),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => _copyEmail(context),
                    icon: const MelodyIcon(MelodyGlyph.copy, size: 18),
                    label: const Text('Copy email'),
                  ),
                ],
              ),
            ),
          ],
        ),
        SettingsGroup(
          title: 'Get in touch',
          children: [
            SettingsLink(
              title: 'Feedback',
              subtitle: 'Share an idea or report a problem',
              icon: MelodyGlyph.feedback,
              onTap: () => _compose(context, feedback: true),
            ),
            SettingsLink(
              title: 'Contact developer',
              subtitle: 'Open your email app',
              icon: MelodyGlyph.mail,
              onTap: () => _compose(context, feedback: false),
            ),
          ],
        ),
      ],
    );
  }
}
