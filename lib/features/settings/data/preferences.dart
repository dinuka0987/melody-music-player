import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:shared_preferences/shared_preferences.dart';

class Preferences {
  final SharedPreferences storage;
  Preferences(this.storage);
  T get<T>(String key, T fallback) => storage.get(key) as T? ?? fallback;
  Future<void> set(String key, Object value) async {
    final previous = storage.get(key);
    if (previous == value ||
        (previous is List<String> &&
            value is List<String> &&
            listEquals(previous, value))) {
      return;
    }
    if (value is bool) {
      await storage.setBool(key, value);
    } else if (value is int) {
      await storage.setInt(key, value);
    } else if (value is double) {
      await storage.setDouble(key, value);
    } else if (value is String) {
      await storage.setString(key, value);
    } else if (value is List<String>) {
      await storage.setStringList(key, value);
    }
  }

  List<String> get history => storage.getStringList('searchHistory') ?? [];
  Future<void> search(String query) async {
    if (query.trim().isEmpty) {
      return;
    }
    await set(
      'searchHistory',
      [
        query.trim(),
        ...history.where((v) => v.toLowerCase() != query.trim().toLowerCase()),
      ].take(12).toList(),
    );
  }

  Future<void> saveQueue(List<String> ids, int index, int position) async {
    if (!get('rememberSong', true)) {
      return;
    }
    await set('queue', jsonEncode(ids));
    await set('queueIndex', index);
    await set('position', get('rememberPosition', true) ? position : 0);
  }

  List<String> get savedQueue {
    try {
      return (jsonDecode(get('queue', '[]')) as List).cast<String>();
    } catch (_) {
      return [];
    }
  }
}
