import 'dart:io';

import 'package:flutter/services.dart';

/// Android MediaStore, Storage Access Framework and audio effects bridge.
class DeviceMusic {
  static const channel = MethodChannel('melody/device');
  static const _changes = EventChannel('melody/library_changes');
  Stream<dynamic> get libraryChanges => _changes.receiveBroadcastStream();
  static bool get supported => Platform.isAndroid;
  Future<String> permission({bool request = false}) async => supported
      ? (await channel.invokeMethod<String>(
          request ? 'requestPermission' : 'permission',
        ))!
      : 'unsupported';
  Future<List<Map<String, dynamic>>> scan() async {
    final rows = await channel.invokeListMethod<dynamic>('scan');
    return rows!.map((r) => Map<String, dynamic>.from(r as Map)).toList();
  }

  Future<String?> importFolder(String destination) => channel
      .invokeMethod<String>('importFolder', {'destination': destination});
  Future<void> openSettings() => channel.invokeMethod('openSettings');
  Future<bool> contactDeveloper({required bool feedback}) async =>
      await channel.invokeMethod<bool>('contactDeveloper', {
        'feedback': feedback,
      }) ??
      false;
  Future<void> openLocation(String uri) =>
      channel.invokeMethod('openLocation', {'uri': uri});
  Future<void> share(
    String uri, {
    required String title,
    required String format,
  }) => channel.invokeMethod('share', {
    'uri': uri,
    'title': title,
    'format': format,
  });
  Future<Map<String, dynamic>> duplicates(List<String> uris) async =>
      Map<String, dynamic>.from(
        (await channel.invokeMapMethod<String, dynamic>('duplicates', {
          'uris': uris,
        }))!,
      );
  Future<Map<String, dynamic>> effects(int session) async =>
      Map<String, dynamic>.from(
        (await channel.invokeMapMethod<String, dynamic>('effects', {
          'session': session,
        }))!,
      );
  Future<void> effect(String name, num value, {int? band}) => channel
      .invokeMethod('effect', {'name': name, 'value': value, 'band': band});
}
