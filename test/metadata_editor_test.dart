import 'dart:io';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/services/metadata_editor.dart';

import '../tool/generate_test_audio.dart' as fixtures;

void main() {
  test(
    'Tagless WAV gains metadata while preserving decoded duration and PCM',
    () async {
      final dir = await Directory.systemTemp.createTemp('melody-tags-');
      await fixtures.main([dir.path]);
      final original = File('${dir.path}/Melody verification 1.wav');
      final copy = await original.copy('${dir.path}/test.wav');
      try {
        final before = readMetadata(copy);
        final bytes = await copy.readAsBytes();
        await editMetadataCopy(copy, {
          'title': 'Verified title',
          'artist': 'Verified artist',
          'album': 'Verified album',
          'genre': 'Jazz',
        });
        final after = readMetadata(copy);
        expect(after.title, 'Verified title');
        expect(after.artist, 'Verified artist');
        expect(after.duration, before.duration);
        expect(
          (await copy.readAsBytes()).sublist(
            (await copy.length()) - bytes.length + 44,
          ),
          bytes.sublist(44),
        );
        await editMetadataCopy(copy, {
          'title': 'Second title',
          'artist': 'Same artist',
          'album': 'Album',
          'genre': 'Rock',
        });
        expect(readMetadata(copy).title, 'Second title');
      } finally {
        await dir.delete(recursive: true);
      }
    },
  );
}
