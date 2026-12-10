import '../../../shared/widgets/melody_icons.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/app_controller.dart';
import '../../../shared/widgets/common.dart';

class SleepTimerScreen extends ConsumerWidget {
  const SleepTimerScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(appProvider).audio;
    return PageFrame(
      title: 'Sleep timer',
      body: StreamBuilder<DateTime?>(
        stream: audio?.timerChanges.stream,
        initialData: audio?.sleepDeadline,
        builder: (_, snapshot) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const MelodyIcon(
              MelodyIcons.bedtime_outlined,
              size: 72,
              color: Color(0xFF67D5FE),
            ),
            const SizedBox(height: 24),
            Text(
              snapshot.data == null
                  ? 'Drift off to your music.'
                  : 'Playback pauses at ${TimeOfDay.fromDateTime(snapshot.data!).format(context)}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            for (final minutes in [15, 30, 45, 60])
              Card(
                child: ListTile(
                  title: Text('$minutes minutes'),
                  trailing: const MelodyIcon(MelodyIcons.chevron_right),
                  onTap: () => audio?.setSleepTimer(Duration(minutes: minutes)),
                ),
              ),
            Card(
              child: ListTile(
                title: const Text('Custom timer'),
                leading: const MelodyIcon(MelodyIcons.timer_outlined),
                onTap: () async {
                  final text = await textInput(context, 'Minutes (1–1440)');
                  final minutes = int.tryParse(text ?? '');
                  if (minutes != null && minutes >= 1 && minutes <= 1440) {
                    audio?.setSleepTimer(Duration(minutes: minutes));
                  } else if (text != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Enter a whole number from 1 to 1440.'),
                      ),
                    );
                  }
                },
              ),
            ),
            if (snapshot.data != null)
              TextButton(
                onPressed: () => audio?.setSleepTimer(null),
                child: const Text('Cancel timer'),
              ),
          ],
        ),
      ),
    );
  }
}
