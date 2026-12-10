<p align="center">
  <img src="docs/images/melody-logo.svg" alt="Melody music player logo" width="112" />
</p>

# Melody — Smart Offline Music Player

**Your music. Your moment.**

Melody is a Flutter Android music player that automatically finds the music already stored on your phone. Organize your library, create playlists, adjust your sound, and listen offline. An optional built-in browser lets you browse websites and download direct audio files for offline playback.

No music uploads, account, API key, or backend server is required.

**Built with:** Flutter · Dart · Riverpod · SQLite · Android MediaStore

[Screenshots](#screenshots) · [Features](#features) · [Setup and run](#setup-and-run) · [Build an APK](#build-an-apk) · [Developer](#developer)

## Screenshots

These are real app captures from development builds. Some show test-library tracks. The latest page gradients, artwork-based player backgrounds, and mini-player refinements may differ from these captures.

<table>
  <tr>
    <th>Home</th>
    <th>Library</th>
    <th>Now Playing</th>
  </tr>
  <tr>
    <td><img src="docs/screenshots/redesign/design-home.png" alt="Home with local recommendations and floating navigation" width="220" /></td>
    <td><img src="docs/screenshots/redesign/design-library.png" alt="Music library with songs and category navigation" width="220" /></td>
    <td><img src="docs/screenshots/redesign/player.png" alt="Now Playing with a vinyl record, seek ring, and playback controls" width="220" /></td>
  </tr>
  <tr>
    <th>Playlist</th>
    <th>Search</th>
    <th>Equalizer</th>
  </tr>
  <tr>
    <td><img src="docs/screenshots/redesign/design-playlist.png" alt="Playlist details with artwork and reorderable songs" width="220" /></td>
    <td><img src="docs/screenshots/redesign/design-search.png" alt="Search results grouped into songs, artists, and albums" width="220" /></td>
    <td><img src="docs/screenshots/redesign/equalizer.png" alt="Equalizer curve, presets, bass boost, and surround controls" width="220" /></td>
  </tr>
  <tr>
    <th>Settings</th>
    <th>Browser</th>
    <th>Downloads</th>
  </tr>
  <tr>
    <td><img src="docs/screenshots/redesign/design-settings.png" alt="Settings grouped into preferences, music, downloads, and app information" width="220" /></td>
    <td><img src="docs/screenshots/redesign/design-browser-home.png" alt="Built-in music browser with address and search field" width="220" /></td>
    <td><img src="docs/screenshots/redesign/design-downloads.png" alt="Audio download manager" width="220" /></td>
  </tr>
</table>

### Image files

All image references above are relative paths, so they work when this project is uploaded to GitHub. Keep the `docs` directory alongside `README.md`.

| Image | Repository file |
| --- | --- |
| Project logo | `docs/images/melody-logo.svg` |
| Home | `docs/screenshots/redesign/design-home.png` |
| Library | `docs/screenshots/redesign/design-library.png` |
| Now Playing | `docs/screenshots/redesign/player.png` |
| Playlist | `docs/screenshots/redesign/design-playlist.png` |
| Search | `docs/screenshots/redesign/design-search.png` |
| Equalizer | `docs/screenshots/redesign/equalizer.png` |
| Settings | `docs/screenshots/redesign/design-settings.png` |
| Browser | `docs/screenshots/redesign/design-browser-home.png` |
| Downloads | `docs/screenshots/redesign/design-downloads.png` |

Replace the files at these paths with newer screenshots to refresh the gallery. Additional screenshots and animation recordings are in [`docs/screenshots/redesign/`](docs/screenshots/redesign/).

## Features

### Music library

- Automatically discovers shared audio on startup, when returning to the app, and when Android reports library changes.
- Browse songs, albums, artists, genres, and folders; switch between list and grid views and sort your songs.
- Read embedded artwork and metadata, with fallback artwork for tracks without covers.
- Find local recommendations, favorites, recently played songs, and albums on Home.
- Hide selected music folders, find exact duplicates, and optionally import files or folders.
- Removing music from the library hides it without deleting the original file.

### Playback

- Offline playback with background audio, notification controls, lock-screen controls, and an Android media session.
- Play/pause, next/previous, seeking, shuffle, repeat off/all/one, volume, and playback speed.
- Rotating vinyl artwork and an interactive semicircular seek ring.
- Full player and mini player use blurred cover artwork with smooth color transitions.
- Swipe down from the full player's header or upper artwork to return to the mini player without interrupting playback.
- View, append, reorder, remove, and clear queued songs.
- Optional queue/position restoration, play/pause fades, and a sleep timer.

### Playlists, search, and lyrics

- Create playlists with names and descriptions; search and select several songs at once.
- Rename playlists, add/remove songs, drag to reorder, play, shuffle, or append a playlist to the queue.
- Search local songs, artists, albums, genres, folders, and playlists, with recent-search history.
- Read embedded lyrics, save local lyrics, and use supported LRC timestamps for highlighting and tap-to-seek.
- View song details and share a local audio file through Android's share sheet.
- Edit supported metadata on privately imported copies; shared device originals remain read-only.

### Sound and appearance

- Native equalizer, presets, bass boost, and virtualizer where supported by the phone.
- Separate saved sound settings for Bluetooth, USB, Speaker, Headset, and Wireless profiles. These profiles apply effects; they do not switch Android audio output.
- Dark, light, and system themes with blue-gray gradients, pink and cyan accents, bundled Poppins fonts, and custom vector icons.
- Floating rounded icon-only navigation and mini player, artwork transitions, and reduced-motion support.
- Simple Settings pages and **About Melody → Developer details**, including email, feedback, and contact actions.

### Browser and downloads

- Browse websites or search from the Browser tab.
- Download direct MP3, M4A, AAC, WAV, FLAC, OGG, OPUS, and WMA links after validation.
- Confirm filenames, choose Wi-Fi-only downloads, view progress, cancel, retry, and play completed downloads.
- Android Download Manager handles background downloads.
- The mini player is hidden on Browser; existing music playback continues.

Website availability, file permissions, and device codecs can affect playback/download support. Melody does not convert video into MP3, bypass website restrictions, decrypt media, or download JavaScript blobs or streaming playlists. Audio crossfading between songs and ReplayGain normalization are not implemented; visual artwork crossfades and optional play/pause fades are supported.

## Requirements

Android is the implemented and tested application target. The other generated platform directories are not complete ports of the Android features.

| Requirement | Project configuration |
| --- | --- |
| Flutter | Developed with **3.50.1 stable**; use this version to reproduce the recorded builds |
| Dart | **3.14.0**; `pubspec.yaml` requires `^3.14.0` |
| Android device | Android **7.0 / API 24** or newer with the tested Flutter configuration |
| Android tooling | Android Studio, Android SDK, platform tools, and an emulator or USB-connected phone |
| Compile/target SDK | API **36** with the tested Flutter SDK; inherited from `flutter.compileSdkVersion` / `flutter.targetSdkVersion` |
| Android NDK | **28.2.13676358** with the tested Flutter SDK; inherited from `flutter.ndkVersion` |
| Java | Use the JDK configured by Android Studio/`flutter doctor`; the project's Java/Kotlin bytecode target is **17** |
| Development OS | Windows was used for the recorded development and validation |

Internet access is needed for the initial SDK/dependency setup and the optional browser/download features. Existing local music plays offline. No `.env`, cloud database, or application API credentials are required.

## Setup and run

### 1. Get the project

Clone your GitHub repository, replacing `YOUR_REPOSITORY_URL` with its HTTPS or SSH URL:

```bash
git clone YOUR_REPOSITORY_URL melody
cd melody
```

Run the following commands from the directory containing **`pubspec.yaml`**. If you publish the outer workspace instead of the Flutter project itself, enter its `music_player` subdirectory first.

### 2. Check the development tools

```bash
flutter --version
flutter doctor -v
flutter doctor --android-licenses
```

Complete Android toolchain setup reported by `flutter doctor`, then install the required SDK/NDK components through Android Studio's SDK Manager.

### 3. Install dependencies

```bash
flutter pub get
```

Keep `pubspec.lock` in the repository so contributors start from the same resolved dependency versions.

### 4. Start an emulator or connect a phone

For an emulator:

```bash
flutter emulators
flutter emulators --launch YOUR_EMULATOR_ID
flutter devices
```

Replace `YOUR_EMULATOR_ID` with an ID listed by `flutter emulators`. The development machine used `Pixel_8`; other machines may have different emulator names.

For a physical Android phone, enable Developer options and USB debugging, connect the phone by USB, accept its debugging authorization prompt, and confirm that it appears in `flutter devices`.

### 5. Run Melody

```bash
flutter run
```

If several devices are available, choose one explicitly:

```bash
flutter run -d YOUR_DEVICE_ID
```

For example, an Android emulator may appear as `emulator-5554`.

In VS Code, open the folder containing `pubspec.yaml`, select an Android device, and press **F5**. In Android Studio, open the same Flutter project and run `lib/main.dart` on an Android device.

### 6. Allow access to music

On first launch, tap **Find my music** and allow audio access. Songs already indexed in your phone's music library will appear automatically. You do not need to upload songs into the app.

If the emulator has no music, add audio files using Android Studio Device Explorer or drag an audio file into the emulator. Place files in shared storage such as `Music` or `Download`; Android must index them before automatic discovery can show them. Optional imports are available under **Settings → Music library**.

Hot reload updates most Flutter UI changes. For Android manifest, Kotlin, launcher icon, or native plugin changes, stop the running app and run `flutter run` again.

## Using Melody

| Area | What to do |
| --- | --- |
| Home | Tap song artwork to play, start Shuffle all, or browse your local recommendations and favorites |
| Library | Browse songs, artists, albums, genres, and folders; open a song menu for favorites, playlists, queue, share, and details |
| Search | Enter part of a title, artist, album, genre, folder, or playlist; use Show all songs to expand matching tracks |
| Playlists | Create a playlist, select songs from the phone library, then manage or reorder its tracks |
| Now Playing | Seek around the record, control playback, open track details, or swipe down to collapse |
| Equalizer | Enable supported audio effects and adjust the graph, preset, or boost controls |
| Browser | Enter a website/search term or use Download audio link, confirm the download, then open Downloads for its status |
| Settings | Change appearance, playback, music folders, browser preferences, permissions, and app information |

On Android 10+, browser downloads are saved under **`Downloads/Melody`**. On Android 7–9, completed files use app storage and are imported into Melody. Downloaded files are added to the local library when the relevant audio access is available.

## Build an APK

From the Flutter project root:

```bash
# Development build
flutter build apk --debug

# Universal release build
flutter build apk --release

# Optional: smaller APKs for individual CPU architectures
flutter build apk --release --split-per-abi
```

| Build | Output |
| --- | --- |
| Debug | `build/app/outputs/flutter-apk/app-debug.apk` |
| Universal release | `build/app/outputs/flutter-apk/app-release.apk` |
| Split releases | `build/app/outputs/flutter-apk/app-<abi>-release.apk` |

Install a generated APK on a connected device:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Use `adb -s YOUR_DEVICE_ID install -r ...` when multiple Android devices are connected.

The release configuration currently uses the **development signing key** and application ID **`com.example.music_player`**. Configure your own release signing and final application ID before distributing through an app store. Changing the application ID also requires updating the Android package/namespace references consistently.

The `build/` directory is ignored. To provide downloadable APKs on GitHub, attach the APK to a GitHub Release rather than linking to a local `D:` path in this README. No hosted release URL is assumed here.

## Tests and validation

Run checks sequentially from the project root:

```bash
dart format --output=none --set-exit-if-changed lib test integration_test tool
flutter analyze
flutter test
```

With an Android emulator/device connected, replace `YOUR_DEVICE_ID` below:

```bash
flutter test integration_test/player_flow_test.dart -d YOUR_DEVICE_ID
flutter test integration_test/browser_flow_test.dart -d YOUR_DEVICE_ID
```

The integration tests exercise real Android playback and downloads using generated local test audio. They can replace the development app on the selected device, so use a dedicated test emulator. The share integration test is opt-in and requires host interaction to dismiss Android's chooser; see the validation notes before enabling it.

Recorded validation includes **44 unit/widget tests**, Android player/browser integration checks, and a release APK build. These are recorded results, not a live CI badge. See [`docs/TESTING.md`](docs/TESTING.md) for the exact scope, earlier UI captures, and physical-device checks still needed.

Avoid running Flutter tests and Android release builds at the same time: they can regenerate different plugin registration files in the same project.

## Project structure

```text
music_player/
├── lib/
│   ├── main.dart                  # Application entry point and font licenses
│   ├── app/                       # App shell, navigation, shared theme/gradient
│   ├── core/
│   │   ├── database/              # SQLite schema and database setup
│   │   └── services/              # Android device bridge and shared services
│   ├── features/
│   │   ├── browser/               # Web browsing and audio downloads
│   │   ├── home/                  # Recommendations and collection dashboard
│   │   ├── library/               # Song models, scanning, persistence, browsing
│   │   ├── player/                # Audio handler, queue state, artwork, lyrics
│   │   ├── playlists/             # Playlist creation, selection, and editing
│   │   ├── queue/                 # Queue view and reordering
│   │   ├── search/                # Local search and search history
│   │   ├── settings/              # Preferences, equalizer, about, developer
│   │   └── sleep_timer/           # Sleep timer presets and custom duration
│   └── shared/                    # Providers and reusable widgets/custom icons
├── android/                       # Android app, manifest, native bridge, icons
├── assets/fonts/                  # Bundled Poppins fonts and font license
├── docs/
│   ├── images/                    # README logo
│   ├── screenshots/               # App screenshots and animation recordings
│   ├── DEPENDENCIES.md             # Dependency roles and references
│   ├── REQUIREMENTS.md             # Original project specification
│   └── TESTING.md                  # Recorded checks and device validation notes
├── integration_test/              # Android end-to-end flows and fixtures
├── test/                          # Unit and widget tests
├── tool/                          # Local benchmark and generated audio helpers
├── pubspec.yaml                   # Application metadata, dependencies, assets
├── pubspec.lock                   # Resolved dependency versions
└── README.md
```

### Main files

| File | Responsibility |
| --- | --- |
| [`lib/main.dart`](lib/main.dart) | Starts the app and registers bundled font licenses |
| [`lib/app/app.dart`](lib/app/app.dart) | Application initialization and five-tab navigation |
| [`lib/app/theme/app_theme.dart`](lib/app/theme/app_theme.dart) | Theme colors, typography, and control styling |
| [`lib/app/theme/melody_scaffold.dart`](lib/app/theme/melody_scaffold.dart) | Shared page gradient |
| [`lib/shared/providers/app_controller.dart`](lib/shared/providers/app_controller.dart) | Library/application state and service wiring |
| [`lib/features/player/data/melody_audio_handler.dart`](lib/features/player/data/melody_audio_handler.dart) | Playback, queue, media session, and persistence |
| [`lib/features/player/presentation/player_screen.dart`](lib/features/player/presentation/player_screen.dart) | Mini player and full player |
| [`lib/features/player/presentation/player_artwork_background.dart`](lib/features/player/presentation/player_artwork_background.dart) | Blurred artwork backgrounds |
| [`lib/features/settings/presentation/developer_details_screen.dart`](lib/features/settings/presentation/developer_details_screen.dart) | Developer information and email actions |
| [`android/app/src/main/kotlin/com/example/music_player/MainActivity.kt`](android/app/src/main/kotlin/com/example/music_player/MainActivity.kt) | MediaStore, permissions, imports, sharing, email drafts, and audio effects |

## Technology

| Technology | Purpose |
| --- | --- |
| Flutter / Dart | Application UI, interactions, and application logic |
| Riverpod | Shared state and dependency wiring |
| `just_audio` / `audio_service` / `audio_session` | Audio decoding, background playback, focus, and media controls |
| SQLite / `sqflite` | Songs, playlists, membership, and listening history |
| `shared_preferences` | Appearance, playback choices, recent searches, and saved queue |
| `audio_metadata_reader` | Imported-file metadata, artwork, lyrics, and supported tag edits |
| Android MediaStore / Storage Access Framework | Phone music discovery and user-selected folders |
| Android WebView / Download Manager | Optional browsing and direct audio downloads |
| Kotlin platform channels | Native permissions, sharing, contact actions, and effects |

Resolved package versions and details are in [`pubspec.lock`](pubspec.lock) and [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md).

## Privacy and permissions

- Android 13+ requests **Music and audio** access (`READ_MEDIA_AUDIO`). Android 7–12 uses read-only external-storage access.
- Songs, playlists, favorites, lyrics, history, and preferences are stored on the device. Melody has no account system, analytics backend, or music-upload service.
- Browser requests go to the websites/search provider you choose; websites can use cookies and their own advertising. Browser settings can clear website data.
- Sharing opens Android's share sheet with temporary read access to the selected file. Feedback/contact opens an email draft; Melody does not send it automatically.
- Removing an entry from the library does not delete the original. Uninstalling removes private app data/imports. Public downloads saved on Android 10+ remain in `Downloads/Melody`.
- Android's foreground playback service provides media controls while music plays.

The in-app privacy page is available under **Settings → About Melody → Privacy policy**.

## Troubleshooting

| Problem | What to check |
| --- | --- |
| `flutter` is not recognized | Add your Flutter SDK's `bin` directory to `PATH`, reopen the terminal, and run `flutter doctor -v` |
| Dependency resolution fails | Check that Dart satisfies `^3.14.0`; start with the tested Flutter version and run `flutter pub get` |
| No Android device appears | Run `flutter devices`; start an AVD or authorize USB debugging on the phone |
| No songs appear | Allow audio access, check hidden-folder settings, and confirm that audio exists in shared storage and is indexed by Android |
| Audio permission was permanently denied | Open **Settings → App permissions** and allow Music and audio access in Android settings |
| Equalizer or surround is unavailable | Effects depend on the phone and active audio session; unsupported controls are disabled |
| A download fails | Open a valid direct audio link; check the network, Wi-Fi-only setting, site restrictions, and whether the link expired |
| Contact developer cannot open email | Install/configure an email app, or use **Copy email** and contact the developer manually |
| Native changes or launcher icon do not update | Stop the app, rebuild/reinstall it, and relaunch; hot reload only updates Dart UI code |
| Release build mentions `IntegrationTestPlugin` | Finish test commands, then rerun `flutter build apk --release` by itself so release plugin registration is regenerated |
| Windows Kotlin cache errors across drives | This project disables Kotlin incremental compilation in `android/gradle.properties` for the existing cross-drive setup |

## Contributing and publishing

For a change, use a branch, describe the problem and expected behavior, and run the relevant format, analysis, and test checks. Include screenshots for visible UI changes and a device/API description for Android-specific behavior.

When publishing the repository:

- Use the Flutter project directory containing this README and `pubspec.yaml` as the repository root, or clearly retain its subdirectory structure.
- Include `lib/`, `android/`, `assets/`, `docs/`, tests, `pubspec.yaml`, and `pubspec.lock`. The fonts and screenshot files referenced here must be uploaded too.
- Keep generated builds, logs, `.dart_tool/`, `android/local.properties`, signing files, and credentials out of commits. The existing ignore files cover these locations.
- Choose a project license and add its `LICENSE` file if you want to declare one.
- Add an APK to GitHub Releases when you are ready to provide an installable download.

This project does not include automated GitHub CI configuration. An app-store release still requires your own signing configuration and device compatibility validation, including Bluetooth/headset behavior and manufacturer background-playback restrictions.

## Developer

**Dinuka Dilshan**

- Email: [dinukadilshan1009@gmail.com](mailto:dinukadilshan1009@gmail.com)
- In the app: **Settings → About Melody → Developer details**
- Feedback: open a GitHub issue after the repository is published, or use the in-app Feedback action to prepare an email draft.

For bug reports, include the app version, Android version/device model, steps to reproduce, and what you expected to happen. Share only the information needed to explain the issue.

## License and credits

A project-wide `LICENSE` file has not been added to this repository. No open-source license is claimed by this README.

Poppins Regular and SemiBold are bundled under the [SIL Open Font License](assets/fonts/OFL.txt). Dependency license details are available in **About Melody → Licenses**. Music and cover artwork shown in screenshots are demonstration/library content and are not bundled as a sample music collection in the application.

See the [original requirements](docs/REQUIREMENTS.md), [dependency notes](docs/DEPENDENCIES.md), and [validation notes](docs/TESTING.md) for further technical details.

