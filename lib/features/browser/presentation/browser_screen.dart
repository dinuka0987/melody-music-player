import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/providers/app_controller.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/melody_icons.dart';
import '../data/music_downloads.dart';
import '../domain/browser_address.dart';

class BrowserScreen extends ConsumerStatefulWidget {
  final bool active;
  const BrowserScreen({super.key, required this.active});
  @override
  ConsumerState<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends ConsumerState<BrowserScreen>
    with WidgetsBindingObserver {
  final address = TextEditingController();
  final addressFocus = FocusNode();
  final downloads = MusicDownloads();
  final completed = <int>{};
  MethodChannel? browser;
  Timer? polling;
  List<Map<String, dynamic>> rows = [];
  String pageUrl = '', pageTitle = '';
  String? pageError, listError;
  bool home = true, showingDownloads = false, initialized = false;
  bool back = false,
      forward = false,
      preparing = false,
      checking = false,
      refreshing = false,
      fatal = false;
  int progress = 100, generation = 0;
  bool get android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    updatePolling();
  }

  @override
  void didUpdateWidget(BrowserScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      unawaited(
        command('active', {
          'value': widget.active && !home && !showingDownloads,
        }),
      );
      updatePolling();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      updatePolling();
    } else {
      polling?.cancel();
      unawaited(command('active', {'value': false}));
    }
  }

  void updatePolling() {
    polling?.cancel();
    if (widget.active && android) {
      unawaited(refresh());
      polling = Timer.periodic(const Duration(seconds: 2), (_) {
        if (showingDownloads ||
            rows.any(
              (r) => ['running', 'queued', 'waiting'].contains(r['state']),
            )) {
          unawaited(refresh());
        }
      });
      unawaited(command('active', {'value': !home && !showingDownloads}));
    }
  }

  Future<void> command(String action, [Map<String, dynamic>? args]) async {
    try {
      await browser?.invokeMethod<void>(action, args);
    } on PlatformException catch (error) {
      if (mounted) setState(() => pageError = error.message);
    }
  }

  Future<void> onNative(MethodCall call) async {
    if (!mounted) return;
    final data = Map<String, dynamic>.from(call.arguments as Map);
    if (call.method == 'download') {
      if (!widget.active || home || showingDownloads) return;
      await prepare(data['url'] as String, referer: data['referer'] as String?);
    } else if (call.method == 'link') {
      final url = data['url'] as String;
      final chosen = await showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: ListTile(
            leading: const MelodyIcon(MelodyGlyph.download),
            title: const Text('Download linked audio'),
            subtitle: Text(url, maxLines: 2, overflow: TextOverflow.ellipsis),
            onTap: () => Navigator.pop(context, true),
          ),
        ),
      );
      if (chosen == true && mounted) await prepare(url, referer: pageUrl);
    } else if (call.method == 'state') {
      setState(() {
        pageUrl = data['url'] as String? ?? pageUrl;
        pageTitle = data['title'] as String? ?? '';
        back = data['back'] == true;
        forward = data['forward'] == true;
        progress = (data['progress'] as num?)?.toInt() ?? 100;
        pageError = data['error'] as String?;
        if (pageError != null) progress = 100;
        fatal = data['fatal'] == true;
        if (!addressFocus.hasFocus && pageUrl != 'about:blank') {
          address.text = pageUrl;
        }
      });
    }
  }

  Future<void> navigate(String input) async {
    if (!android) {
      message('The browser is available on Android.');
      return;
    }
    try {
      final uri = browserAddress(input);
      final url = uri.toString();
      addressFocus.unfocus();
      if (const {
        'mp3',
        'm4a',
        'aac',
        'wav',
        'flac',
        'ogg',
        'opus',
        'wma',
      }.contains(uri.path.split('.').last.toLowerCase())) {
        await prepare(url, referer: pageUrl);
        return;
      }
      setState(() {
        home = false;
        showingDownloads = false;
        pageError = null;
        pageUrl = url;
        address.text = url;
        if (fatal) {
          generation++;
          browser = null;
          fatal = false;
          initialized = false;
        }
        initialized = true;
      });
      if (browser != null) await command('load', {'url': url});
    } on FormatException catch (error) {
      message(error.message);
    }
  }

  Future<void> refresh() async {
    if (!android || refreshing) return;
    refreshing = true;
    try {
      final loaded = await downloads.list();
      if (!mounted) return;
      var discovered = false;
      for (final row in loaded) {
        if (row['state'] == 'complete' && completed.add(row['id'] as int)) {
          discovered = true;
        }
      }
      setState(() {
        rows = loaded;
        listError = null;
      });
      if (discovered) await ref.read(appProvider).scan();
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => listError = error.message ?? 'Downloads could not be loaded.',
        );
      }
    } finally {
      refreshing = false;
    }
  }

  void message(String value) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));
    }
  }

  Future<void> prepare(String url, {String? referer}) async {
    if (preparing || !widget.active) return;
    setState(() {
      preparing = true;
      checking = true;
    });
    try {
      final info = await downloads.prepare(url, referer: referer);
      if (!mounted || !widget.active) return;
      setState(() => checking = false);
      final prefs = ref.read(appProvider).preferences;
      final choice = await showDialog<_DownloadChoice>(
        context: context,
        builder: (_) => _DownloadConfirmation(
          info: info,
          wifiOnly: prefs.get('wifiDownloads', false),
        ),
      );
      if (choice == null || !mounted) return;
      await downloads.enqueue(
        info['token'] as String,
        choice.name,
        choice.wifiOnly,
      );
      await prefs.set('wifiDownloads', choice.wifiOnly);
      if (!mounted) return;
      setState(() => showingDownloads = true);
      await command('active', {'value': false});
      await refresh();
      message('Download queued. You can keep using Melody.');
    } on PlatformException catch (error) {
      message(error.message ?? 'The audio link could not be downloaded.');
    } finally {
      if (mounted) {
        setState(() {
          preparing = false;
          checking = false;
        });
      }
    }
  }

  Future<void> enterDownload() async {
    final link = await showDialog<String>(
      context: context,
      builder: (_) => const _AudioLinkDialog(),
    );
    if (link != null && mounted) {
      try {
        final uri = Uri.tryParse(link.trim());
        if (uri == null ||
            !['http', 'https'].contains(uri.scheme) ||
            uri.host.isEmpty) {
          message('Paste the full HTTP or HTTPS audio file link.');
          return;
        }
        await prepare(uri.toString(), referer: pageUrl);
      } on FormatException {
        message('This download link is invalid.');
      }
    }
  }

  Future<void> play(Map<String, dynamic> row) async {
    try {
      final track = await downloads.song(row['id'] as int);
      if (!mounted) return;
      final app = ref.read(appProvider);
      await app.scan();
      final indexed = app.songs
          .where((song) => song.fileName == track.fileName)
          .firstOrNull;
      await app.audio?.load([indexed ?? track]);
    } on PlatformException catch (error) {
      message(error.message ?? 'This file is no longer available.');
    }
  }

  void showHome() {
    addressFocus.unfocus();
    setState(() {
      home = true;
      showingDownloads = false;
      address.clear();
    });
    unawaited(command('active', {'value': false}));
  }

  @override
  void dispose() {
    polling?.cancel();
    browser?.setMethodCallHandler(null);
    WidgetsBinding.instance.removeObserver(this);
    address.dispose();
    addressFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !widget.active || (home && !showingDownloads),
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || !widget.active) return;
        if (showingDownloads) {
          setState(() => showingDownloads = false);
          unawaited(command('active', {'value': !home}));
        } else if (back && !home) {
          unawaited(command('back'));
        } else {
          showHome();
        }
      },
      child: Column(
        children: [
          AppBar(
            title: Text(showingDownloads ? 'Downloads' : 'Browser'),
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                tooltip: showingDownloads
                    ? 'Return to browser'
                    : 'Your downloads',
                icon: MelodyIcon(
                  showingDownloads ? MelodyGlyph.globe : MelodyGlyph.download,
                ),
                onPressed: () {
                  addressFocus.unfocus();
                  setState(() => showingDownloads = !showingDownloads);
                  unawaited(
                    command('active', {'value': !showingDownloads && !home}),
                  );
                  if (showingDownloads) unawaited(refresh());
                },
              ),
              PopupMenuButton<String>(
                tooltip: 'Browser options',
                icon: const MelodyIcon(MelodyGlyph.more),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'link',
                    child: Text('Download audio link'),
                  ),
                  const PopupMenuItem(
                    value: 'clear',
                    child: Text('Clear browsing data'),
                  ),
                ],
                onSelected: (value) async {
                  if (value == 'link') {
                    await enterDownload();
                  } else if (await confirm(
                    context,
                    'Clear browsing data?',
                    'Clears browser history, website cookies and cache. Downloaded music stays on your phone.',
                  )) {
                    await downloads.clearBrowsing();
                    if (browser != null && !fatal) await command('clear');
                    if (mounted) {
                      showHome();
                      message('Browsing data cleared.');
                    }
                  }
                },
              ),
            ],
          ),
          if (!showingDownloads)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: TextField(
                key: const ValueKey('browser-address'),
                controller: address,
                focusNode: addressFocus,
                textInputAction: TextInputAction.go,
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
                onSubmitted: navigate,
                decoration: InputDecoration(
                  hintText: 'Search music or enter a website',
                  prefixIcon: const MelodyIcon(MelodyGlyph.search, size: 20),
                  prefixIconConstraints: const BoxConstraints.tightFor(
                    width: 48,
                    height: 48,
                  ),
                  suffixIcon: IconButton(
                    tooltip: 'Open website or search',
                    onPressed: () => navigate(address.text),
                    icon: const MelodyIcon(MelodyGlyph.forward, size: 20),
                  ),
                ),
              ),
            ),
          if (checking || (!showingDownloads && !home && progress < 100))
            LinearProgressIndicator(
              value: checking ? null : progress / 100,
              minHeight: 2,
            ),
          if (pageError != null && !home && !showingDownloads)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      pageError!,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        fatal ? navigate(pageUrl) : command('reload'),
                    child: Text(fatal ? 'Reopen' : 'Retry'),
                  ),
                ],
              ),
            ),
          Expanded(
            key: const ValueKey('browser-content'),
            child: Stack(
              children: [
                if (initialized)
                  Positioned.fill(
                    child: Offstage(
                      offstage: home || showingDownloads,
                      child: AndroidView(
                        key: ValueKey('music-browser-$generation'),
                        viewType: 'melody/browser',
                        layoutDirection: TextDirection.ltr,
                        gestureRecognizers: {
                          Factory<OneSequenceGestureRecognizer>(
                            () => EagerGestureRecognizer(),
                          ),
                        },
                        onPlatformViewCreated: (id) {
                          if (!mounted) return;
                          browser = MethodChannel('melody/browser/$id')
                            ..setMethodCallHandler(onNative);
                          unawaited(command('load', {'url': pageUrl}));
                          unawaited(
                            command('active', {
                              'value':
                                  widget.active && !home && !showingDownloads,
                            }),
                          );
                        },
                      ),
                    ),
                  ),
                if (showingDownloads)
                  Positioned.fill(child: downloadList())
                else if (home)
                  Positioned.fill(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            MelodyIcon(
                              MelodyGlyph.globe,
                              size: 72,
                              color: scheme.secondary,
                            ),
                            const SizedBox(height: 22),
                            Text(
                              'Find your next song.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Search the web, browse a website, or paste a direct audio link.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                            FilledButton.icon(
                              onPressed: preparing ? null : enterDownload,
                              icon: const MelodyIcon(MelodyGlyph.download),
                              label: const Text('Download audio link'),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Browsing needs internet. Downloaded songs play offline.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (!showingDownloads)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    tooltip: 'Previous webpage',
                    onPressed: !home && back ? () => command('back') : null,
                    icon: const MelodyIcon(MelodyGlyph.back),
                  ),
                  IconButton(
                    tooltip: 'Next webpage',
                    onPressed: !home && forward
                        ? () => command('forward')
                        : null,
                    icon: const MelodyIcon(MelodyGlyph.forward),
                  ),
                  IconButton(
                    tooltip: 'Browser home',
                    onPressed: showHome,
                    icon: const MelodyIcon(MelodyGlyph.home),
                  ),
                  IconButton(
                    tooltip: progress < 100
                        ? 'Stop loading webpage'
                        : 'Reload webpage',
                    onPressed: home
                        ? null
                        : () => command(progress < 100 ? 'stop' : 'reload'),
                    icon: MelodyIcon(
                      progress < 100 ? MelodyGlyph.close : MelodyGlyph.refresh,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Download audio link',
                    onPressed: preparing ? null : enterDownload,
                    icon: const MelodyIcon(MelodyGlyph.download),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget downloadList() {
    if (listError != null) {
      return EmptyState(
        title: 'Downloads unavailable',
        message: listError!,
        action: 'Retry',
        onAction: refresh,
      );
    }
    if (rows.isEmpty) {
      return EmptyState(
        icon: MelodyGlyph.download,
        title: 'No downloads yet',
        message:
            'Download an audio file from a website or paste its direct link.',
        action: 'Add audio link',
        onAction: enterDownload,
      );
    }
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: rows.length,
        itemBuilder: (_, index) {
          final row = rows[index];
          final state = row['state'] as String;
          final active = ['running', 'queued', 'waiting'].contains(state);
          final total = row['total'] as int, received = row['received'] as int;
          return Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const MelodyIcon(MelodyGlyph.audioFile, size: 29),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          row['name'] as String,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      if (state == 'complete')
                        IconButton(
                          tooltip: 'Play ${row['name']}',
                          onPressed: () => play(row),
                          icon: const MelodyIcon(MelodyGlyph.play),
                        ),
                      PopupMenuButton<String>(
                        tooltip: 'Options for ${row['name']}',
                        icon: const MelodyIcon(MelodyGlyph.more),
                        itemBuilder: (_) => [
                          if (active)
                            const PopupMenuItem(
                              value: 'cancel',
                              child: Text('Cancel download'),
                            ),
                          if (['failed', 'missing', 'invalid'].contains(state))
                            const PopupMenuItem(
                              value: 'retry',
                              child: Text('Retry download'),
                            ),
                          if (!active)
                            const PopupMenuItem(
                              value: 'forget',
                              child: Text('Remove from list'),
                            ),
                        ],
                        onSelected: (value) async {
                          try {
                            if (value == 'retry') {
                              await prepare(
                                row['url'] as String,
                                referer: pageUrl,
                              );
                            } else if (value == 'cancel') {
                              await downloads.cancel(row['id'] as int);
                            } else {
                              await downloads.forget(row['id'] as int);
                            }
                            await refresh();
                          } on PlatformException catch (error) {
                            message(
                              error.message ??
                                  'This download could not be changed.',
                            );
                          }
                        },
                      ),
                    ],
                  ),
                  Text(
                    row['message'] as String,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (active) ...[
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: total > 0
                          ? (received / total).clamp(0.0, 1.0)
                          : null,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${downloadBytes(received)} / ${downloadBytes(total)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DownloadChoice {
  final String name;
  final bool wifiOnly;
  const _DownloadChoice(this.name, this.wifiOnly);
}

class _DownloadConfirmation extends StatefulWidget {
  final Map<String, dynamic> info;
  final bool wifiOnly;
  const _DownloadConfirmation({required this.info, required this.wifiOnly});
  @override
  State<_DownloadConfirmation> createState() => _DownloadConfirmationState();
}

class _DownloadConfirmationState extends State<_DownloadConfirmation> {
  late final name = TextEditingController(text: widget.info['name'] as String);
  late bool wifiOnly = widget.wifiOnly;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Download audio'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${widget.info['host']}\n${downloadBytes(widget.info['size'] as int)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'File name'),
          ),
          const SizedBox(height: 10),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Wi-Fi only'),
            value: wifiOnly,
            onChanged: (value) => setState(() => wifiOnly = value ?? false),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (name.text.trim().isNotEmpty) {
            Navigator.pop(context, _DownloadChoice(name.text.trim(), wifiOnly));
          }
        },
        child: const Text('Download'),
      ),
    ],
  );
}

class _AudioLinkDialog extends StatefulWidget {
  const _AudioLinkDialog();
  @override
  State<_AudioLinkDialog> createState() => _AudioLinkDialogState();
}

class _AudioLinkDialogState extends State<_AudioLinkDialog> {
  final link = TextEditingController();
  @override
  void dispose() {
    link.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Audio download link'),
    content: TextField(
      controller: link,
      autofocus: true,
      keyboardType: TextInputType.url,
      autocorrect: false,
      maxLines: 3,
      decoration: const InputDecoration(
        hintText: 'https://website.com/song.mp3',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (link.text.trim().isNotEmpty) {
            Navigator.pop(context, link.text.trim());
          }
        },
        child: const Text('Check link'),
      ),
    ],
  );
}
