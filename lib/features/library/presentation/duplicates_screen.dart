import '../../../shared/widgets/melody_icons.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/app_controller.dart';
import '../../../shared/widgets/common.dart';
import '../domain/song.dart';

class DuplicatesScreen extends ConsumerStatefulWidget {
  const DuplicatesScreen({super.key});
  @override
  ConsumerState<DuplicatesScreen> createState() => _DuplicatesScreenState();
}

class _DuplicatesScreenState extends ConsumerState<DuplicatesScreen> {
  List<List<Song>>? groups;
  int skipped = 0;
  String? error;
  @override
  void initState() {
    super.initState();
    find();
  }

  Future<void> find() async {
    final app = ref.read(appProvider);
    try {
      final byUri = {for (final song in app.songs) song.filePath: song};
      final result = await app.device.duplicates(byUri.keys.toList());
      groups = (result['groups'] as List)
          .map(
            (g) =>
                (g as List).map((uri) => byUri[uri]).whereType<Song>().toList(),
          )
          .toList();
      skipped = result['skipped'] as int;
    } catch (e) {
      error = '$e';
    }
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'Duplicate audio',
    body: error != null
        ? EmptyState(title: 'Couldn’t compare files', message: error!)
        : groups == null
        ? const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 20),
                Text('Comparing file contents on this device…'),
              ],
            ),
          )
        : groups!.isEmpty
        ? EmptyState(
            icon: MelodyIcons.check_circle_outline,
            title: 'No duplicate audio',
            message:
                'All readable files have different contents.${skipped > 0 ? '\n$skipped unavailable files were skipped.' : ''}',
          )
        : ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  '${groups!.length} groups of identical files. Removing a library entry keeps the original file.${skipped > 0 ? ' $skipped unavailable files skipped.' : ''}',
                ),
              ),
              for (var i = 0; i < groups!.length; i++)
                Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          'Identical audio · ${groups![i].length} copies',
                        ),
                      ),
                      for (final song in groups![i]) SongTile(song: song),
                    ],
                  ),
                ),
            ],
          ),
  );
}
