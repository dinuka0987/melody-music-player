import 'package:flutter/services.dart';

import '../../library/domain/song.dart';

class MusicDownloads {
  static const channel = MethodChannel('melody/downloads');
  Future<Map<String, dynamic>> prepare(String url, {String? referer}) async =>
      Map<String, dynamic>.from(
        (await channel.invokeMapMethod<String, dynamic>('prepare', {
          'url': url,
          'referer': referer,
        }))!,
      );
  Future<int> enqueue(String token, String name, bool wifiOnly) async =>
      (await channel.invokeMethod<int>('enqueue', {
        'token': token,
        'name': name,
        'wifiOnly': wifiOnly,
      }))!;
  Future<List<Map<String, dynamic>>> list() async =>
      (await channel.invokeListMethod<dynamic>('list') ?? [])
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
  Future<void> clearBrowsing() => channel.invokeMethod('clearBrowsing');
  Future<void> cancel(int id) => channel.invokeMethod('cancel', {'id': id});
  Future<void> forget(int id) => channel.invokeMethod('forget', {'id': id});
  Future<Song> song(int id) async => Song.fromMap(
    Map<String, dynamic>.from(
      (await channel.invokeMapMethod<String, dynamic>('song', {'id': id}))!,
    ),
  );
}
