# Dependencies

Resolved versions are committed in `pubspec.lock`. `flutter pub get` selects mutually compatible packages; avoid upgrading the lockfile without rerunning Android builds and integration tests.

| Package | Purpose |
| --- | --- |
| flutter_riverpod 3.5.0 | Dependency injection, initialization and observable application state |
| material_ui 1.12.0 | Material widgets extracted from the current Flutter SDK |
| sqflite 2.4.6 | Android local SQLite database, transactions and relationships |
| just_audio 0.10.6 | Native local audio decoding, gapless queues, speed and shuffle |
| audio_service 0.18.19 | Android foreground playback service, notifications and media session |
| audio_session 0.2.4 | Music audio focus, interruptions and unplug handling through just_audio |
| audio_metadata_reader 1.8.1 | Offline imported metadata/artwork, embedded lyrics and supported tag edits |
| file_picker 13.4.1 | Android file selection with temporary copies |
| shared_preferences 2.5.6 | Local preferences, recent searches and resumable playback state |
| path_provider 2.1.6 / path 1.9.1 | Private import/cache paths and path manipulation |
| crypto 3.0.8 | Streaming SHA-256 content fingerprints for import deduplication |
| flutter_test / integration_test | Widget, unit and real Android integration tests |
| sqflite_common_ffi 2.4.7 (development only) | Execute the real SQLite schema/repository in desktop tests |

Android scanning, SAF folder traversal, media permissions and session audio effects use platform APIs through `melody/device`. No deprecated storage permission plugin or unmaintained music-query plugin is needed.

Poppins Regular and Semi Bold are bundled under the SIL Open Font License in `assets/fonts/`. The license is bundled and registered in the in-app license viewer. The redesign adds no runtime dependency or font download requirement. Records, seek arcs, equalizer graphs and dials are rendered with Flutter widgets and painters. Application icons are custom vector paths in `lib/shared/widgets/melody_icons.dart`; no icon-font package or network asset is used for them. Existing button tooltips, focus targets and enabled/disabled states are retained.

Primary references: [just_audio](https://pub.dev/packages/just_audio), [audio_service](https://pub.dev/packages/audio_service), [audio metadata reader](https://pub.dev/packages/audio_metadata_reader), [Android shared audio](https://developer.android.com/training/data-storage/shared/media), [Kotlin compilation caches](https://kotlinlang.org/docs/gradle-compilation-and-caches.html).
