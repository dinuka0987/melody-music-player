# Validation

Validation date: 2026-12-05 (Asia/Colombo).

## Automated checks

- `flutter analyze`: clean.
- `flutter test`: 44 unit/widget tests passed, including a real 10,000-row SQLite workload (under one second on this development computer; not a device scanning benchmark).
- `flutter test integration_test/player_flow_test.dart -d emulator-5554`: passed on the Pixel 8 emulator, Android 17 / API 37, x86_64.
- `flutter build apk --debug --target-platform android-x64`: built and installed successfully.
- `flutter build apk --release`: built and installed successfully (universal APK, approximately 56.6 MB).

## Launcher icon without a white surround

The manifest now references mipmap/ic_launcher for both standard and round launcher icons. Android 8+ uses an adaptive icon with an opaque, full-bleed Melody blue-gray background and a separate foreground containing the existing pink record/cyan tonearm. Android supplies the launcher mask rather than wrapping the old legacy drawable in a white circle. Older devices retain the existing vector through a legacy mipmap alias; the splash drawable remains available. XML parsing and the Android release resource/build checks validate the change. Launcher changes require installing the rebuilt app; hot reload cannot update Android resources.

Reference: [Android adaptive icons](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive).

## Developer details and contact

About Melody now links to Developer details: Dinuka Dilshan, dinukadilshan1009@gmail.com, a selectable address and Copy email action. Feedback and Contact developer request separate email drafts through the existing Android device channel. Native ACTION_SENDTO uses a fixed mailto recipient, URL-encoded subject/body and no attachments. Melody never sends the draft. Missing mail handlers return a copyable-address dialog; platform errors use the same fallback. The page follows the shared gradient and custom vector icons.

Widget checks cover About navigation, the exact developer/email fields, copying, separate feedback/contact requests, no-mail-app fallback and large-text layout in both themes. Native changes require a full app rebuild/restart, not hot reload.

## Artwork-based player background

Now Playing uses the current song's local embedded cover as a full-screen blurred color wash behind the header and controls. A theme-aware surface overlay preserves text/control contrast, with a 600 ms crossfade on cover changes and immediate updates when reduced motion is enabled. Covers decode at 384 px width, and the filtered layer is isolated behind a repaint boundary; playback position updates do not animate the background. No network images or palette-extraction dependency are used. Missing/unreadable covers reveal the shared page gradient; the background ignores touches and accessibility focus. The mini player reuses the same effect inside its rounded clip, with a lighter blur and horizontal surface overlay for the compact layout. Both players follow the current artwork and keep their fallback backgrounds when artwork is unavailable. The Browser tab still hides the mini player. Other pages keep the shared page gradient.

Two widget tests exercise real PNG file decoding, successive cover changes, transition completion, control taps, missing/no artwork and reduced motion in dark/light themes, including an 80 px compact viewport.

## Shared page background

All app-owned screens use MelodyScaffold, including startup, onboarding, the main tabs, Settings subpages, Now Playing, Equalizer, song details and collection/playlist pages. The shared static gradient blends the theme's blue-gray surfaces with subtle cyan and pink tints, with separate light/dark colors derived from the existing scheme. Each route paints a complete background for navigation transitions. App bars are transparent at rest and use a nearly opaque surface when content scrolls beneath them. Floating controls retain their existing surfaces and transparent outer spacing. Website contents and embedded album artwork retain their original colors.

Analysis and all 41 unit/widget tests passed after this change. Home previews for both themes were rendered with Flutter into build/gradient-previews; the running Android debug session was left in place.

## Rounded bottom navigation

The five main tabs use the existing custom icons in a 68 px pill with 18 px side margins, rounded corners, a subtle shadow and a circular pink selection highlight. Labels are hidden visually and retained for accessibility and long-press tooltips. The main shell extends its page behind the floating controls: the surrounding space has no opaque footer background. Home, Search, Library collections and playlist lists retain bottom scroll clearance so their final items can move above the overlay; song lists use the inherited inset. Browser content respects that inset to keep website controls reachable. Safe-area spacing keeps the bar above Android system navigation. The mini player above it now also has 18 px side margins and 32 px rounded corners, with its progress indicator and tap feedback clipped to the rounded surface. The Browser tab hides the mini player without changing audio playback; returning to a music tab restores it. Widget navigation checks cover hiding and restoring the player. Playback controls and the artwork transition remain available on screens that show the shared mini player. Playlist widget flows and native player/navigation integration use the destinations directly so hidden labels do not affect navigation checks.

## Simpler settings

The main Settings page has seven readable entries in three groups: Appearance, Playback, Equalizer, Music library, Browser & downloads, App permissions and About Melody. Detailed controls live on focused pages with larger labels, short descriptions, grouped cards and scrollable selection sheets. Existing preference keys are preserved. Theme and opening-tab choices include Browser; playback keeps speed, shuffle, repeat, fades and queue/resume choices. Dependent resume/progress controls are disabled when queue retention is off.

Hidden folders now use a checkbox list of music folders plus previously excluded paths instead of requiring typed paths. Absolute selections hide only the selected folder and its descendants, preserving similarly named siblings; older relative exclusion rules remain compatible. Imports, duplicate detection and temporary-file cleanup remain under Music library. Wi-Fi defaults and website-data cleanup are under Browser & downloads. Supported formats, licenses, privacy and human-readable library information are under About; database schema/path text is no longer shown in Settings.

Five added tests verify saved appearance/startup/playback preferences, dependent controls, folder selection and rescan, download preferences and website-data cleanup, folder matching and layout at 170% text scaling in both themes. Android integration also navigates the new Settings pages, switches the real app theme, selects Browser startup and changes the real decoder speed before restoring defaults. Screenshots: `docs/screenshots/redesign/design-settings.png`, `design-settings-appearance.png`, `design-settings-playback.png` and `design-settings-library.png`.

## Song sharing

The shared song menu now includes Share with a custom vector icon. It opens Android ACTION_SEND with the audio attachment, MIME type and title. Shared MediaStore/download content URIs receive temporary read access via EXTRA_STREAM and ClipData. Private imports use an unexported FileProvider limited to the imports directory; receiving apps get no write grant or general private-directory access. Imported content-hash prefixes are omitted from attachment display names.

Two menu tests verify sharing content URIs and private file URIs and closing the menu. Native Android verification opened and dismissed the system share chooser for both a generated private MP3 (its filename preview was visible) and shared MediaStore audio. Missing files and HTTP URLs were rejected. No recipient was selected and no file was transmitted to another app. Preview: `docs/screenshots/redesign/share-sheet.png`.

Native chooser verification is opt-in because Android's system UI needs host dismissal: run `flutter test integration_test/share_flow_test.dart -d emulator-5554 --dart-define=VERIFY_ANDROID_SHARE=true --no-uninstall`, inspect the two choosers and press Android Back on each. The ordinary integration directory run skips this manual system-UI flow. Platform behavior follows [Android secure file sharing](https://developer.android.com/training/secure-file-sharing/share-file).

## Browser and downloads

A fifth Browser tab uses Android WebView and Download Manager through local platform channels; no third-party browser/downloader dependency was added. It supports address/search input, back/forward/reload/stop, direct audio-link confirmation, optional Wi-Fi-only transfers, progress/status, retry/cancel, completed-file playback and removing history without deleting completed music. Browser state is retained when changing between the page and download list. Website media pauses when leaving the tab. Direct MP3 addresses open the download confirmation without creating an empty browser page.

Android 10+ downloads use Downloads/Melody and MediaScanner/MediaStore. Older versions use app-scoped storage and copy completed audio into private imports. Library audio permission is still required to discover shared music; completed downloads remain playable directly through the app's own download URI. Web browsing requires internet; local playback remains offline. The privacy page now describes search requests, website cookies, background transfers and public downloads remaining after uninstalling.

`flutter test integration_test -d emulator-5554 --no-uninstall` passes both browser and player flows. The browser flow uses a generated MP3 tone and deterministic local HTTP server, exercises real WebView navigation, checks redirects and Content-Disposition, rejects HTML pages (including fake .mp3 pages), non-HTTP schemes and 404s, confirms exact downloaded bytes, metadata, status persistence, library discovery, actual decoder playback, the WebView-to-download-confirmation flow and native cancellation. Only test-created download IDs are removed. Unit/widget tests cover URL handling, confirmation, Wi-Fi choice, queue/cancellation and existing app behavior.

Release APK background verification: a generated 960,973-byte, 60-second MP3 was served slowly by a host HTTP server through an adb loopback tunnel. Melody was force-stopped during the active transfer. Android completed the file; its SHA-256 matched the source bytes, and after reopening the app the persisted row displayed Complete. The generated file and its app history entry were removed. The emulator host-alias route was unreliable for Download Manager, so the verification used adb reverse. The public-HTTPS UI automation check was inconclusive and is not counted as a pass.

The browser exposes no JavaScript-to-native interface, blocks file/content/intent navigation and mixed content, cancels certificate errors and retains Android Safe Browsing. Plain HTTP websites are allowed for browser compatibility. Cookies and referrers are passed to file requests where available. Download names are sanitized, collisions receive numbered names, and unsupported/non-audio responses are rejected. Completed files are checked by the native metadata reader before playback/indexing.

Streaming/DRM extraction, video conversion and blob URLs are not implemented; websites may restrict downloads. Physical tests remain needed for API 24-28 storage, metered Wi-Fi, real disconnections/roaming, large files, insufficient space, manufacturer background restrictions and website-specific authentication/challenges. Browser/download screenshots are in `docs/screenshots/redesign/design-browser-home.png` and `design-downloads.png`.

Platform references: [Android Download Manager](https://developer.android.com/reference/android/app/DownloadManager), [download destinations and scoped storage](https://developer.android.com/reference/android/app/DownloadManager.Request#setDestinationInExternalPublicDir(java.lang.String,java.lang.String)), [Android WebView](https://developer.android.com/reference/android/webkit/WebView). Community context: [Android Storage in 2026: Scoped Storage, SAF, and Why Filesystem Abstractions Still Matter](https://dev.to/slambyte/android-storage-in-2026-scoped-storage-saf-and-why-filesystem-abstractions-still-matter-30e); this was one relevant article, not a community consensus. The implementation uses Android's primary API contracts.

## Search reference layout

Search results preview three compact songs with record artwork, cyan artist names, muted album/duration text and custom overflow actions. The pink Show all songs control opens a lazily built list of every matching song; Back retains the original query. Artist summaries precede album cards and show album/track counts. Album cards use cover-plus-record artwork, cyan artist names, track counts and real total duration. Collection rows retain expansion transitions and queue/play/shuffle actions. The Browse your music heading and category chips have been removed from Search.

The search widget test checks a four-match preview/full-list flow, exclusion of unrelated songs, query retention, artist totals, opening the correct album, empty results and clearing. A narrow-screen recent-search heading overflow was fixed. Android integration verifies searching by artist, playing an actual matching file from Show all songs and returning with the query retained. Preview: `docs/screenshots/redesign/search-results.png`.

## Genre selection motion

The supplied GIF was inspected across its 241 frames. Genre cards use a dark panel, angled artwork, centered name and track count. Tapping a genre expands the tapped card bounds into the collection page while its shared artwork travels into the header. The diagonal image mask opens into a full rectangle and reverses on return; artwork and page use the same easing and a straight shared-element path. The image shuttle keeps a fixed decode size during the flight. Back reverses the reveal to the retained source list. The same 560 ms opening / 420 ms closing collection transition applies to album/artist/folder rows, playlist cards and collection search results. Ordinary tab, settings and player navigation retain their existing motion; Home song artwork still plays directly without opening a new page.

Reduced motion uses zero-duration collection transitions. A covered source cannot stack duplicate collection routes. The reveal keeps the destination widget stable between frames and updates only its clip; list rows remain lazily built. Tests verify tapped-card bounds, intermediate expansion, interrupted reverse navigation, retained source state and reduced motion. Android integration opens and returns from both album and genre collections using real library data. Preview frames: `docs/screenshots/redesign/genre-selection-0.png` through `genre-selection-7.png`.

## Playlist reference layout

Playlist detail uses an artwork collage behind the overlaid navigation, uppercase playlist name, track count and total minutes. A single pink circular play button leads into compact song rows with custom dotted drag handles, record artwork, title/artist/album, an order badge, duration and an overflow menu. The header scrolls away into a pinned navigation bar; the mini player stays available.

Search filters this playlist without changing membership or order. Reordering is disabled while filtered. Add songs, shuffle, rename, description, queue and delete remain in Playlist options; each song menu retains removal and the existing song actions. Failed reorder persistence restores the previous visible order.

Widget tests verify playlist CRUD, picker selections, filtering without membership changes and persisted drag order. Android integration verifies the primary play button, shuffle menu and queue append using the actual decoder. Preview: `docs/screenshots/redesign/playlist-detail.png` (generated test audio has fallback artwork; real songs use embedded covers).

## Reliability and performance improvements

- Decoder and queue edits execute in order. A newer song selection supersedes an older pending selection, and pause/clear intent survives loading. Native integration verifies simultaneous selections, pause during loading, concurrent queue additions, and clear during a pending load; native sequence and published queue agree.
- Volume is bounded and persisted. Speed is bounded to the supported UI range. Corrupt files report an error and subsequent valid playback recovers.
- Queue artwork metadata no longer performs synchronous file checks for every item. Paused playback no longer saves the queue every five seconds, and unchanged preferences skip platform writes.
- Play history refreshes only the affected database row, rather than reloading the entire library and republishing the queue. Song lookup uses an ID index. Search skips grouping for an empty query and caches results until query/library/playlist changes.
- Rebuilt and installed the universal release APK. Onboarding audio permission discovered existing shared music; tapping Home artwork loaded its content URI. Android media-session play resumed it in the background; the session reported PLAYING with an active queue item and no error. Paused playback and returned to the app after verification.
- Removed the unavailable Crossfade settings tile. Song details omits bitrate, sample rate, date added, folder, file name, location, play count, the external-app action and the metadata footer, as requested. Stored metadata remains available to scanning and playback.

Reproduce the sorting benchmark with `dart run tool/benchmark_library.dart`. It sorts 10,000 deterministic shuffled songs, warms up once, and reports the median of seven measured runs on this development computer:

| Sort | Before | After |
| --- | ---: | ---: |
| Title | 502.99 ms | 9.76 ms |
| Artist | 339.81 ms | 6.62 ms |
| Duration | 528.27 ms | 2.40 ms |

These are host Dart sorting measurements, not Android frame-time or scanning measurements. Physical-device release checks below remain required.

## Release APK device checks

Verified on the API 37 emulator using the actual release APK:

A cold boot with SwiftShader graphics was used for the final visual verification.

- Denied the audio permission, retried, then granted it through Android's permission dialog.
- Scanned two shared Music-folder WAV files using MediaStore and played their content URIs.
- Pressed Home and confirmed `active=true`, `PLAYING` and `isForeground=true` through Android's system service reports.
- Verified an Android MediaStyle notification with previous, play/pause and next actions. Release resource shrinking preserves the icons resolved dynamically by audio_service.
- Dispatched system pause, next and play commands; the session changed to PAUSED, selected the second file, then resumed PLAYING.
- Turned the screen off and confirmed playback continued with an active media session.
- Restarted the process and verified the queue and a paused playback position were restored.
- Removed the generated shared audio and confirmed the final library contained zero songs. The scanner also opens and closes a read-only descriptor before accepting each MediaStore row, rejecting stale records whose files are already missing.
- Inspected the Home, full player and native notification visually. Screenshots are in `docs/screenshots/` and show generated verification audio, not bundled sample songs.

Generated device audio was removed after verification. The final Home library contains no generated songs.

Release APK SHA-256: `26543B2F7993B8189FF5A19A5A9F8AB9DA537E5F77714DDB270E839315816C4D`.

The Android integration uses real generated WAV files and the actual just_audio decoder, audio_service session, platform bridge and sqflite database. It checks metadata extraction/editing, identical-file comparison, permissions status, native MediaStore query, play/pause, progressing playback position, clamped seeks, ten-second seek actions, next/previous, queue move/remove/append, shuffle order preservation, repeat configuration, speed, volume, automatic advancement, stopping at the end, sleep-timer expiry, saved queue, persistent favorites through scan reconciliation, playlist membership, mini/full player and queue navigation, case-insensitive search, changing to light mode, corrupted-file rejection and recovery, and rejection of orphan listening-history records.

The WAV metadata regression test verifies repeated edits and compares the entire PCM payload with the original bytes. A temporary staging file is validated before the imported copy is replaced. Original shared device files are never written.

## Home browsing and automatic discovery update

Recently added and Most played have been removed from Home; both remain available in Library.

- All 17 unit/widget tests passed. New checks cover local recommendation ranking, preserving artwork, opening favorites inline, tapping a cover to reveal its album songs without adding a route, and an empty Home that requests phone access rather than uploads.
- Android integration previously verified Home selection without pushing a route. Current widget tests verify Favorites filter existing artwork sections in place, cover taps do not add a selected collection/gallery block or another route, and the Continue listening card is absent.
- Verified the rebuilt release APK on API 37: while Home stayed foreground, a newly indexed shared WAV appeared automatically through the MediaStore content observer. No import, refresh button, tab switch or activity resume was used. Deleting that verification file automatically returned the Home library to zero songs.
- Home artwork, navigation and the persistent mini player remain present. The old `screenshots/home-inline.png` captures a superseded selection layout; both that boxed layout and its later standalone gallery have been removed.
- Automatic discovery is always enabled and refreshes on startup and resume. Android audio permission must be allowed. Optional imports are accessible in Settings.

## Playlists tab update

- Widget tests exercise the fourth navigation tab, a single mini player, playlist creation with an automatic song picker, search, selecting shown results, existing-song indicators, saved membership, rename, description editing, removal and deletion without deleting songs.
- A real long-press drag verifies saved playlist order. The startup preference can open Playlists directly.
- The Android integration exercises playlist creation and selection, shuffle playback through the native decoder, appending the playlist to the queue, and deletion.

## Reference design update

The interface uses bundled Poppins Regular/Semi Bold with blue-gray surfaces, pink #E32A76 and cyan #67D5FE. Existing embedded artwork remains visible; verification WAVs without artwork use the local record fallback.

- Interaction tests cover seeking across the record arc, stopping continuous rotation under reduced motion, frequency-curve editing/disabled input, and Library category changes without navigation.
- Android integration covers the redesigned Library, player, playlist and Search screens. It enables the native equalizer, applies Dance and verifies that the displayed band levels changed where the device supports equalization.
- Optional screenshots can be captured with `flutter test integration_test/player_flow_test.dart -d emulator-5554 --no-uninstall --dart-define=DESIGN_SCREENSHOTS=true`. They are saved under the test app's `files/design-*.png`; copy them with adb run-as before replacing the test build.
- Earlier screenshots represent previous versions of the interface.
- Search places Browse your music and its category chips above the search field, followed by recent searches/results. The page uses one scrolling viewport so the keyboard can reveal the input on smaller screens. Search and playlist input fields use centered 20-pixel custom search icons inside 48-pixel prefix slots, rather than stretching the icon to fill the slot.
- Scan/refresh icons and the manual scan/auto-scan setting have been removed. Production discovery ignores the legacy `autoScan=false` preference. The private-fixture integration controller explicitly isolates its library; normal app construction always enables discovery.
- Verified the production entry point on API 37 with generated, tagged MP3s and embedded JPEG covers: a song present before startup appeared automatically despite the legacy disabled preference; another song added while Home stayed foreground appeared without navigation or refresh; title/album/artwork edits were refreshed; and MediaStore deletions marked the files unavailable. Artist, album, genre, duration, folder and readable embedded artwork were checked. Only generated QA files were removed afterward.
- Now Playing supports interactive swipe-down collapse from its header and upper artwork. Short drags snap back; longer drags or downward flicks return to the existing mini player through the route/hero animation. Unit tests exercise completion and cancellation with normal/reduced motion. Android integration verifies that playback, the current song and queue survive collapse, and that tapping the mini player reopens Now Playing.
- The song toolbar keeps Play all, Shuffle, sorting, song count and embedded queue/view actions on a single horizontal row. It scrolls sideways when the available width is too small, preserving control sizes and labels.
- The Library shortcut row (Favorites, Recently added, Recently played, Most played and the import button) has been removed. The category tabs now sit directly above their content.
- Reference-motion update: full-width 420 ms horizontal tab slides with easing, swipe navigation and retained page state; scrolling category indicator; expanding artwork for collections; and a bottom-up player route. Tests cover interrupted transitions, saved text, swipes, reversible routes and reduced motion. Android integration runs transitions with motion enabled, verifies the mini player stays in the same rectangle, opens and closes an album collection, swipes to Genres, and captures transition frames when screenshot capture is enabled.
- The equalizer follows the supplied compact layout: top enable switch, sound-profile tabs, editable graph, horizontal presets and two draggable circular dials. It has no mini player, introductory text, Band controls section or visible sliders. The circular-control test covers tapping, dragging, committing and disabled input; Android checks profile restoration and reads back native bass strength after changing the dial. Profile tabs apply saved sound settings to the current session; they do not reroute Android audio.
- Home omits the offline tagline, song-count/no-connection message, and the entire Explore your collection block. The Favorites/Playlists/Folders shortcut row and all See all links have been removed from Home. Artwork sections and direct cover-tap playback remain available; Home widget checks verify that removal and retained artwork. Section headings have 14 logical pixels of bottom spacing so removing the See all buttons does not collapse the gap above the images.
- The supplied icon sheet has been recreated with custom vector paths for all explicit application icons, including transport controls, stacked library, heart, stopwatch, disc/note, gear, shuffle/repeat and colored playlist-note badges. Theme back/close actions and the playlist menu use the same custom set.
- The player no longer shows the ten-second seek/file-format row, inline lyrics or edit prompt, or Queue/Sleep/Sound/Lyrics action chips. Android integration asserts that these controls are absent while playback, navigation and the seek ring remain functional.

## Repeat device verification

```powershell
dart run tool/generate_test_audio.dart
```

This writes two quiet, audible 90-second PCM WAV fixtures under `build/test-fixtures/`. They are testing files, not application assets. Copy them to an emulator's Music folder and trigger the Android media scanner, or use Melody's file picker to import them. Delete test files after verification.

1. Start with audio permission denied; verify first-run rationale, denial, permanent denial and Android settings recovery.
2. Grant audio access, scan, and confirm both files appear in All songs and their folder. Check albums/artists/genres fallbacks and sort/list/grid controls.
3. Play a file and press Home. Check that playback position keeps advancing and the Android notification contains previous, play/pause and next controls.
4. Dispatch Android media play/pause/next/previous and inspect `adb shell dumpsys media_session`. Lock the screen and use lock-screen controls.
5. Use file selection and SAF folder selection, cancel each picker, then import files. Reimport the same content and compare with duplicate detection. Confirm removal only hides a library entry.
6. Create a playlist, select several songs, reorder, remove, rename and delete. Restart the app and check favorites, preferences, playlist membership and paused playback restoration.
7. Open the equalizer after playback starts. Try the supported bands/bass/virtualizer; unsupported effects must be clearly labeled.
8. Test sleep presets/custom/cancellation, speed, play/pause fades, plain lyrics and LRC timestamps. Add lyrics and restart to confirm persistence.
9. Remove an original audio file outside Melody and refresh. Confirm that it disappears and that other playlists/favorites remain intact.

## Physical-device release checks still required

Emulator testing cannot establish hardware compatibility. Before distribution, test actual Bluetooth and wired headset buttons, incoming phone calls, audio-focus duck/resume with other apps, manufacturer battery/background restrictions, multiple Android versions (especially API 24–32 versus 33+ permissions), actual MP3/AAC/M4A/FLAC/OGG/OPUS collections and device-specific WMA support, large real storage libraries, corrupt files, SD cards, revoked SAF grants, and system storage pressure. Use TalkBack and increased system font sizes across all routes. Configure a private signing key and final application ID for store releases.

Crossfade and ReplayGain normalization are unavailable, and English is the implemented language. Effects are device/session dependent. WAV INFO metadata editing supports Latin characters; unsupported metadata writes fail without replacing the imported file.

















