# Project: Melody – Smart Offline Music Player

## 1. Project Overview

Develop a complete, modern, feature-rich offline music player mobile application using Flutter and Dart.

The application must allow users to discover, import, organize, manage, and play music files stored locally on their mobile devices.

The application should support popular audio formats, including:
- MP3
- WAV
- AAC
- M4A
- FLAC
- OGG
- OPUS
- WMA (if supported by the selected playback library)

The application must work primarily offline without requiring an internet connection.

Build a professional, responsive, visually attractive music player with an intuitive user experience inspired by modern music applications such as Spotify, Apple Music, and Poweramp.

The application must be fully functional. Do not create buttons or screens that are only UI demonstrations. Every feature must work correctly.

## 2. Technology Stack

Use the following technologies:

- Programming Language: Dart
- Framework: Flutter
- Local Database: SQLite using sqflite or Drift
- Audio Playback: just_audio
- Background Audio: audio_service
- Audio Metadata: on_audio_query or another maintained metadata extraction library
- State Management: Riverpod
- Local Preferences: shared_preferences
- File Access: file_picker and an appropriate Android media access solution
- Notifications: audio_service notification integration
- Animations: Flutter built-in animations
- UI Icons: Material Symbols or Lucide icons

Use the latest stable, mutually compatible package versions.

Architecture:
- Clean Architecture
- Feature-based folder structure
- Repository Pattern
- Service Layer
- Separation of UI, business logic, and data layers

## 3. Application Navigation

Create a bottom navigation bar with three primary tabs:

1. Home
2. Library
3. Search

The application must also include a persistent Mini Player above the bottom navigation bar whenever a song is loaded.

Tapping the Mini Player should open the Full Now Playing Screen.

### Home Screen

The Home Screen should include:

- Personalized greeting.
- Recently Played songs.
- Recently Added songs.
- Most Played songs.
- Favorite songs.
- Quick access to playlists.
- Recently played albums.
- Music categories.
- Total number of songs available.
- Continue Listening section.
- Shuffle All button.
- Scan Music / Refresh Library option.

Display music covers using embedded album artwork when available.

If artwork is unavailable, show a professional default music cover.

### Library Screen

The Library Screen should allow users to browse their music collection.

Include the following categories:

1. All Songs
2. Albums
3. Artists
4. Genres
5. Playlists
6. Favorites
7. Folders
8. Recently Added
9. Recently Played
10. Most Played

Each category must have a dedicated browsing screen.

All Songs:
- Display every supported audio file.
- Show song title, artist, album, and duration.
- Sort by song name, artist, album, duration, date added, and file size.
- Support ascending and descending sorting.
- Allow list and grid views.

Albums:
- Group songs by album.
- Display album artwork.
- Show album name, artist, and song count.
- Open an album details screen.
- Play the entire album.

Artists:
- Group music by artist.
- Show artist names and total songs.
- Display available artist artwork.
- Open artist details.
- Play all songs by an artist.

Genres:
- Automatically categorize songs based on their metadata.
- Examples: Pop, Rock, Classical, Hip-Hop, Jazz, Electronic, and other available genres.
- Allow browsing songs by genre.

Playlists:
- Display user-created playlists.
- Create, rename, delete, and edit playlists.
- Add and remove songs.
- Change song order.
- Play an entire playlist.
- Shuffle playlist songs.

Favorites:
- Allow users to add and remove songs from favorites.
- Store favorite status persistently.
- Display all favorite songs.

Folders:
- Browse music according to the original device folder structure.
- Display folder names and song counts.
- Allow playing all songs in a folder.

### Search Screen

Implement a fully functional search system.

Allow users to search by:

- Song title.
- Artist name.
- Album name.
- Genre.
- Playlist name.
- Folder name.

Features:
- Real-time search.
- Search suggestions.
- Search history.
- Clear search history.
- Search result categories.
- Case-insensitive search.
- Partial word matching.
- No-results screen with helpful suggestions.

Search must work against the local music library without requiring internet access.

## 4. Audio Player Functionality

This is the most important component of the application.

Create a professional Full Now Playing Screen.

### Music Information

Display:

- Album artwork.
- Song title.
- Artist name.
- Album name.
- Genre.
- Track number.
- Release year (when available).
- Duration.
- Current playback position.
- Remaining time.
- Audio file format.
- Bitrate and sample rate when available.
- File location when appropriate.

If some metadata is unavailable, hide the missing information or display a suitable fallback.

### Playback Controls

Implement all of the following:

- Play.
- Pause.
- Previous song.
- Next song.
- Seek forward 10 seconds.
- Seek backward 10 seconds.
- Playback progress slider.
- Volume control where supported.
- Shuffle mode.
- Repeat all.
- Repeat one.
- Repeat off.

Playback behavior:

- Previous and next must follow the current queue.
- Seeking must never move before 0 or beyond the song duration.
- Automatically play the next song when the current song finishes.
- Support shuffle without losing the original playlist order.
- Repeat one should replay the current song.
- Repeat all should restart the queue.
- Repeat off should stop after the final song.
- Maintain accurate playback position.
- Display the current playback state immediately.

### Mini Player

Create a persistent Mini Player above the bottom navigation bar.

Display:
- Small album artwork.
- Song title.
- Artist name.
- Play/pause button.
- Next button.
- Progress indicator.

When tapped, open the Full Now Playing Screen.

### Queue Management

Create a playback queue screen.

Features:
- Display currently playing song.
- Display upcoming songs.
- Add songs to the queue.
- Remove songs from the queue.
- Reorder songs using drag and drop.
- Play a selected queued song.
- Clear the queue.
- Add an entire album or playlist to the queue.

## 5. Advanced Music Features

Implement the following additional features.

### Music Management

- Automatically scan supported audio files.
- Manually refresh the music library.
- Add individual music files using the file picker.
- Import music from selected folders where supported.
- Detect duplicate files.
- Remove unavailable or deleted files from the library.
- Preserve playlists and favorites when rescanning.
- Display file information.
- Allow opening the original file location where Android permits it.

Never delete original music files when removing songs from the application's library.

### Playlist Management

- Create custom playlists.
- Rename playlists.
- Delete playlists.
- Add multiple songs.
- Remove songs.
- Reorder songs.
- Shuffle playlists.
- Display playlist artwork.
- Automatically generate playlist covers from the first few songs.
- Store playlists locally.

### Music Details

Create a dedicated song details page.

Display:
- Song title.
- Artist.
- Album.
- Genre.
- Duration.
- File format.
- File size.
- Bitrate.
- Sample rate.
- Date added.
- File path where accessible.

Provide an option to edit supported metadata if technically possible. Do not modify original files without explicit user confirmation.

### Playback Enhancements

- Gapless playback where supported.
- Crossfade between songs (optional).
- Playback speed control.
- Sleep timer.
- Equalizer screen.
- Bass boost.
- Virtualizer.
- Audio effects where supported by the device.
- Fade in and fade out.
- Volume normalization where supported.

Clearly indicate when an audio effect is unavailable on a particular device.

### Sleep Timer

Allow users to configure a timer to stop playback.

Options:
- 15 minutes.
- 30 minutes.
- 45 minutes.
- 60 minutes.
- Custom timer.

Stop audio playback when the timer expires.

### Lyrics

- Display embedded lyrics when available.
- Support synchronized lyrics when available.
- Allow users to view plain lyrics.
- Provide an option to add or edit manually supplied lyrics.

Do not depend on online lyrics services.

## 6. Background Playback and Android Integration

The application must support background audio playback.

Requirements:

- Continue playing music when the application moves to the background.
- Continue playing when the screen is locked.
- Display Android media notifications.
- Display song artwork in notifications when available.
- Provide notification controls for play, pause, next, and previous.
- Integrate with Android lock-screen media controls.
- Handle incoming interruptions appropriately.
- Support headset play/pause buttons.
- Support Bluetooth headset controls.
- Resume playback where appropriate after interruptions.
- Handle audio focus correctly.
- Maintain playback state when navigating between screens.

Use audio_service with just_audio or an equivalent compatible architecture.

Configure the required Android permissions, media session, foreground service, and notification behavior.

## 7. User Interface and Design Requirements

Create a premium-looking music player interface.

Design direction:

- Modern.
- Minimalist.
- Elegant.
- Clean.
- Professional.
- Easy to navigate.

Suggested design system:

Primary background: #101014

Secondary background: #1B1B22

Card background: #25252E

Primary accent: #8B5CF6

Secondary accent: #22D3EE

Primary text: #FFFFFF

Secondary text: #A1A1AA

Use:
- Rounded cards.
- Smooth transitions.
- Subtle shadows.
- Modern typography.
- High-quality album artwork presentation.
- Consistent spacing.
- Attractive loading animations.
- Smooth page transitions.
- Responsive layouts.

### Theme Support

Provide:
- Dark mode.
- Light mode.
- System default theme.

Allow users to change the theme from Settings.

### Now Playing Design

Create an attractive full-screen music player.

Include:
- Large album artwork.
- Song and artist information.
- Animated artwork rotation or subtle visual effects.
- Playback progress slider.
- Playback controls.
- Shuffle and repeat controls.
- Queue access.
- Favorite button.
- More options menu.

Use smooth animations without affecting playback performance.

## 8. Settings Screen

Create a dedicated Settings screen accessible from the Home Screen.

Include:

General:
- Theme selection.
- Language selection where translations are implemented.
- Default music sorting.
- Default startup tab.
- Library scan settings.

Playback:
- Resume playback on application startup.
- Remember last played song.
- Remember playback position.
- Default shuffle behavior.
- Default repeat behavior.
- Crossfade settings.
- Playback speed.

Audio:
- Equalizer.
- Bass boost.
- Audio effects.

Storage:
- Music scan locations.
- Excluded folders.
- Supported file formats.
- Cache management.
- Database information.

Privacy:
- Explain local storage and permissions.
- No unnecessary collection of personal information.

About:
- Application name.
- Version.
- Developer information.
- Open-source licenses.
- Privacy policy.

## 9. Functional Requirements

The application must satisfy the following functional requirements.

FR-01: The application shall request appropriate permissions to access local audio files.

FR-02: The application shall scan and identify supported audio files on the device.

FR-03: The application shall extract available audio metadata.

FR-04: The application shall display all available music files.

FR-05: The application shall categorize songs by album, artist, genre, and folder.

FR-06: The application shall play selected audio files.

FR-07: The application shall support play and pause functionality.

FR-08: The application shall support next and previous track controls.

FR-09: The application shall support 10-second forward and backward seeking.

FR-10: The application shall provide a playback progress slider.

FR-11: The application shall automatically advance to the next track when appropriate.

FR-12: The application shall support shuffle and repeat modes.

FR-13: The application shall allow users to create and manage playlists.

FR-14: The application shall allow users to mark songs as favorites.

FR-15: The application shall provide local music search.

FR-16: The application shall maintain a playback queue.

FR-17: The application shall support background audio playback.

FR-18: The application shall provide Android notification playback controls.

FR-19: The application shall provide a persistent Mini Player.

FR-20: The application shall display detailed information about selected songs.

FR-21: The application shall maintain recently played music history.

FR-22: The application shall allow sorting and filtering music.

FR-23: The application shall provide a sleep timer.

FR-24: The application shall provide configurable application themes.

FR-25: The application shall persist playlists, favorites, settings, and playback preferences.

FR-26: The application shall detect missing or deleted music files during library refresh.

FR-27: The application shall allow users to browse music folders.

FR-28: The application shall handle playback interruptions and audio focus changes.

FR-29: The application shall allow users to control music through compatible headset and Bluetooth media buttons.

FR-30: The application shall recover gracefully from playback errors and unsupported audio files.

## 10. Non-Functional Requirements

NFR-01: Performance
- Application screens should load quickly.
- Music playback should start with minimal delay.
- Scanning must not freeze the user interface.
- Use background processing for expensive operations.

NFR-02: Reliability
- Playback controls must behave consistently.
- The application must handle corrupted or unsupported audio files.
- Database operations must preserve user data.

NFR-03: Usability
- Navigation must be intuitive.
- Controls must be easy to understand.
- Important playback controls must be accessible.
- Maintain consistent UI design.

NFR-04: Compatibility
- Support Android devices running the minimum Android version selected during development.
- Handle Android media permission changes across OS versions.
- Design the architecture to support future iOS compatibility where possible.

NFR-05: Security and Privacy
- Request only necessary permissions.
- Keep music library information locally stored.
- Do not upload users' music files.
- Do not collect unnecessary personal data.

NFR-06: Maintainability
- Use clean architecture.
- Follow Dart coding conventions.
- Separate UI, business logic, and data access.
- Write reusable widgets and services.
- Document important classes and methods.

NFR-07: Scalability
- Support large music libraries.
- Use database indexing and pagination where appropriate.
- Avoid loading all album artwork into memory simultaneously.

NFR-08: Offline Availability
- All primary music player features must work without internet connectivity.
- Do not require online accounts or cloud services.

NFR-09: Accessibility
- Support screen readers.
- Provide appropriate contrast.
- Use accessible labels for playback buttons.
- Support different screen sizes and text scaling.

NFR-10: Battery and Resource Efficiency
- Avoid unnecessary background processing.
- Release audio resources properly.
- Optimize artwork loading and caching.
- Minimize battery consumption.

## 11. Database Design

Use SQLite to persist the music library and user preferences.

Create the following database entities.

### Songs
- id
- title
- artist
- album
- genre
- duration
- filePath
- fileName
- fileFormat
- fileSize
- artworkPath
- bitrate
- sampleRate
- trackNumber
- releaseYear
- dateAdded
- lastPlayed
- playCount
- isFavorite

### Albums
- id
- albumName
- artist
- artworkPath
- releaseYear
- songCount

### Artists
- id
- artistName
- artworkPath
- songCount

### Playlists
- id
- playlistName
- description
- artworkPath
- createdAt
- updatedAt

### PlaylistSongs
- id
- playlistId
- songId
- position

### PlaybackHistory
- id
- songId
- playedAt
- playbackDuration

### AppSettings
- id
- settingKey
- settingValue

Ensure proper database relationships, foreign keys, indexes, and migration support.

Use persistent storage for user-generated playlists and preferences.

## 12. Suggested Project Folder Structure

Organize the Flutter project using a feature-based architecture.

lib/
  main.dart

  app/
    app.dart
    router.dart
    theme/
      app_theme.dart
      light_theme.dart
      dark_theme.dart

  core/
    constants/
    errors/
    utils/
    services/
    database/
    widgets/

  features/
    home/
      data/
      domain/
      presentation/

    library/
      data/
      domain/
      presentation/

    search/
      data/
      domain/
      presentation/

    player/
      data/
      domain/
      presentation/

    playlists/
      data/
      domain/
      presentation/

    favorites/
      data/
      domain/
      presentation/

    albums/
      data/
      domain/
      presentation/

    artists/
      data/
      domain/
      presentation/

    settings/
      data/
      domain/
      presentation/

    queue/
      data/
      domain/
      presentation/

    sleep_timer/
      data/
      domain/
      presentation/

  shared/
    models/
    providers/
    widgets/

## 13. Required Screens

Develop all the following screens:

1. Splash Screen
2. Permission Request Screen
3. Home Screen
4. Library Screen
5. All Songs Screen
6. Albums Screen
7. Album Details Screen
8. Artists Screen
9. Artist Details Screen
10. Genres Screen
11. Genre Details Screen
12. Playlists Screen
13. Playlist Details Screen
14. Favorites Screen
15. Recently Played Screen
16. Most Played Screen
17. Folders Screen
18. Folder Details Screen
19. Search Screen
20. Search Results Screen
21. Mini Player
22. Full Now Playing Screen
23. Playback Queue Screen
24. Song Details Screen
25. Equalizer Screen
26. Sleep Timer Screen
27. Settings Screen
28. About Screen

## 14. Error Handling and Empty States

Implement meaningful UI states for:

- No music files found.
- Permission denied.
- Permission permanently denied.
- Unsupported audio file.
- Corrupted audio file.
- Missing music file.
- Playback initialization failure.
- Empty playlist.
- Empty favorites.
- No search results.
- Database initialization failure.
- Device storage unavailable.

Display clear messages and helpful actions.

Never allow application crashes because of an invalid music file.

## 15. Testing Requirements

Implement and test:

- Audio file scanning.
- Metadata extraction.
- Music categorization.
- Play and pause.
- Next and previous.
- 10-second seeking.
- Playback progress updates.
- Shuffle functionality.
- Repeat functionality.
- Playlist creation and management.
- Favorites persistence.
- Search functionality.
- Queue management.
- Background playback.
- Notification controls.
- Database persistence.
- Permission handling.
- App lifecycle and audio interruptions.
- Large music library performance.

Provide unit tests, widget tests, and integration tests.

## 16. Development Instructions

Follow these development rules strictly.

1. First inspect the development environment and initialize the Flutter project.
2. Establish the application architecture and dependencies.
3. Implement the database and music scanning functionality.
4. Implement the audio playback service.
5. Implement background playback and notification controls.
6. Develop the main navigation and UI screens.
7. Implement the library, categories, search, and playlist features.
8. Implement the advanced music features.
9. Implement settings and preferences.
10. Test every feature on a real Android device or emulator.

Do not attempt to implement everything in one large source file.

Do not use dummy music data in the final application.

Do not create non-functional buttons.

Do not use placeholder playback functionality.

Do not hardcode songs or album information.

Use actual audio files from the device.

Do not overwrite existing project files without inspecting them first.

Maintain a working and compilable application after every development phase.

After completing each phase:
- Run flutter pub get.
- Run dart format .
- Run flutter analyze.
- Fix all compilation errors.
- Test the implemented functionality.

Provide complete source code with correct file locations.

If a feature requires Android-specific native configuration, implement the necessary Android configuration rather than leaving it unfinished.

## 17. Final Deliverables

The final application must include:

- Complete Flutter source code.
- Clean and maintainable project architecture.
- Fully functional music playback.
- Local music library management.
- Playlist and favorites management.
- Background playback.
- Android notification controls.
- Professional UI.
- Dark and light themes.
- Local database.
- Error handling.
- Unit and integration tests.
- README documentation.
- Dependency documentation.
- Android APK build instructions.

## Final Goal

Deliver a production-quality, offline-first Flutter music player that allows users to scan, browse, organize, search, and play music stored on their Android devices.

The application must feel like a complete commercial music player, not a basic student demonstration or static UI prototype.

Prioritize reliable audio playback, a well-organized local music library, excellent user experience, and maintainable code.