import '../../../app/theme/melody_scaffold.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/app_controller.dart';
import '../../../shared/widgets/melody_icons.dart';
import 'effect_dial.dart';
import 'equalizer_graph.dart';

class EqualizerScreen extends ConsumerStatefulWidget {
  const EqualizerScreen({super.key});
  @override
  ConsumerState<EqualizerScreen> createState() => _EqualizerScreenState();
}

class _EqualizerScreenState extends ConsumerState<EqualizerScreen> {
  static const profiles = [
    'Bluetooth',
    'USB',
    'Speaker',
    'Headset',
    'Wireless',
  ];
  static const curves = <String, List<double>>{
    'Default': [0, 0, 0, 0, 0],
    'Classical': [3, 1, -1, 2, 3],
    'Dance': [5, 3, 0, 2, 4],
    'Flat': [0, 0, 0, 0, 0],
    'Folk': [2, 1, 1, 2, 1],
    'Rock': [4, 2, -2, 2, 4],
  };
  Map<String, dynamic>? effects;
  String? error;
  double bass = 0, surround = 0;
  String preset = 'Default', profile = 'Headset';
  bool applying = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final app = ref.read(appProvider);
    final session = app.audio?.player.androidAudioSessionId;
    if (session == null) {
      setState(() => error = 'Play a song to use the equalizer.');
      return;
    }
    try {
      final data = await app.device.effects(session);
      bass = ((data['bassStrength'] as num?) ?? 0).toDouble().clamp(0, 1000);
      surround = ((data['virtualizerStrength'] as num?) ?? 0).toDouble().clamp(
        0,
        1000,
      );
      preset = (data['bands'] as List).any((band) => band['level'] != 0)
          ? 'Custom'
          : 'Default';
      final savedProfile = app.preferences.get('equalizerProfile', 'Headset');
      profile = profiles.contains(savedProfile) ? savedProfile : 'Headset';
      effects = data;
      if (restoreProfile(app, profile)) {
        await applyToDevice(app);
      }
    } catch (_) {
      error = 'Audio effects are unavailable on this device.';
    }
    if (mounted) {
      setState(() {});
    }
  }

  bool restoreProfile(AppController app, String name) {
    try {
      final raw = app.preferences.get('equalizer.$name', '');
      if (raw.isEmpty) {
        return false;
      }
      final saved = jsonDecode(raw) as Map;
      final bands = effects!['bands'] as List;
      final levels = saved['levels'] as List;
      if (levels.length == bands.length) {
        for (var i = 0; i < bands.length; i++) {
          bands[i]['level'] = (levels[i] as num).toDouble().clamp(
            (effects!['min'] as num).toDouble(),
            (effects!['max'] as num).toDouble(),
          );
        }
      }
      effects!['enabled'] = saved['enabled'] == true;
      bass = (saved['bass'] as num).toDouble().clamp(0, 1000);
      surround = (saved['surround'] as num).toDouble().clamp(0, 1000);
      preset = saved['preset'] as String;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> saveProfile(AppController app) async {
    await app.preferences.set('equalizerProfile', profile);
    await app.preferences.set(
      'equalizer.$profile',
      jsonEncode({
        'levels': [for (final band in effects!['bands'] as List) band['level']],
        'enabled': effects!['enabled'],
        'bass': bass,
        'surround': surround,
        'preset': preset,
      }),
    );
  }

  Future<void> applyToDevice(AppController app) async {
    final data = effects!, enabled = data['enabled'] == true;
    if (data['equalizer'] == true) {
      await app.device.effect('enabled', enabled ? 1 : 0);
      for (var i = 0; i < (data['bands'] as List).length; i++) {
        await app.device.effect('band', data['bands'][i]['level'], band: i);
      }
    }
    if (data['bass'] == true) {
      await app.device.effect('bass', enabled ? bass : 0);
    }
    if (data['virtualizer'] == true) {
      await app.device.effect('virtualizer', enabled ? surround : 0);
    }
  }

  Future<void> commit() async {
    if (applying || effects == null) {
      return;
    }
    setState(() => applying = true);
    final app = ref.read(appProvider);
    await app.run(() async {
      try {
        await applyToDevice(app);
        await saveProfile(app);
      } finally {
        if (mounted) {
          setState(() => applying = false);
        }
      }
    });
  }

  Future<void> selectProfile(String name) async {
    if (applying || name == profile) {
      return;
    }
    final app = ref.read(appProvider);
    setState(() => applying = true);
    await app.run(() async {
      try {
        await saveProfile(app);
        profile = name;
        if (!restoreProfile(app, name)) {
          for (final band in effects!['bands'] as List) {
            band['level'] = 0;
          }
          bass = 0;
          surround = 0;
          preset = 'Default';
        }
        await applyToDevice(app);
        await saveProfile(app);
      } finally {
        if (mounted) {
          setState(() => applying = false);
        }
      }
    });
  }

  Future<void> selectPreset(String name) async {
    final data = effects!, bands = data['bands'] as List, curve = curves[name]!;
    setState(() {
      for (var i = 0; i < bands.length; i++) {
        final p = bands.length == 1 ? 2.0 : i * 4 / (bands.length - 1);
        final left = p.floor(), right = p.ceil();
        bands[i]['level'] =
            ((curve[left] + (curve[right] - curve[left]) * (p - left)) * 100)
                .clamp(
                  (data['min'] as num).toDouble(),
                  (data['max'] as num).toDouble(),
                );
      }
      preset = name;
    });
    await commit();
  }

  @override
  Widget build(BuildContext context) {
    final data = effects, scheme = Theme.of(context).colorScheme;
    final enabled = data?['enabled'] == true;
    return MelodyScaffold(
      appBar: AppBar(
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const MelodyIcon(MelodyGlyph.back),
        ),
        title: const Text(
          'EQUALIZER',
          style: TextStyle(fontSize: 12, letterSpacing: 1.5),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Switch(
              value: enabled,
              onChanged:
                  data == null ||
                      applying ||
                      !(data['equalizer'] == true ||
                          data['bass'] == true ||
                          data['virtualizer'] == true)
                  ? null
                  : (value) {
                      setState(() => data['enabled'] = value);
                      commit();
                    },
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    error!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              )
            : data == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.only(bottom: 28),
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        for (final name in profiles)
                          Semantics(
                            label: '$name equalizer profile',
                            selected: profile == name,
                            child: InkWell(
                              onTap: applying
                                  ? null
                                  : () => selectProfile(name),
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  17,
                                  12,
                                  10,
                                ),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      width: 2,
                                      color: profile == name
                                          ? scheme.onSurface
                                          : Colors.transparent,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  name,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: profile == name
                                        ? scheme.onSurface
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (data['equalizer'] == true)
                    EqualizerGraph(
                      levels: [
                        for (final band in data['bands'] as List)
                          (band['level'] as num).toDouble(),
                      ],
                      frequencies: [
                        for (final band in data['bands'] as List)
                          band['frequency'] as int,
                      ],
                      minimum: (data['min'] as num).toDouble(),
                      maximum: (data['max'] as num).toDouble(),
                      enabled: enabled && !applying,
                      onChanged: (index, value) => setState(() {
                        data['bands'][index]['level'] = value;
                        preset = 'Custom';
                      }),
                      onChangeEnd: commit,
                    ),
                  const SizedBox(height: 30),
                  const Center(
                    child: Text(
                      '—  EQUALIZER PRESET  —',
                      style: TextStyle(fontSize: 10, letterSpacing: 1.2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 42,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      children: [
                        for (final name in curves.keys)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              showCheckmark: false,
                              label: Text(name),
                              selected: preset == name,
                              selectedColor: scheme.secondary,
                              backgroundColor: Colors.transparent,
                              side: BorderSide(
                                color: scheme.secondary.withValues(alpha: .7),
                              ),
                              labelStyle: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                color: preset == name
                                    ? scheme.surface
                                    : scheme.onSurface,
                              ),
                              onSelected:
                                  enabled &&
                                      !applying &&
                                      data['equalizer'] == true
                                  ? (_) => selectPreset(name)
                                  : null,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 34),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Row(
                      children: [
                        Expanded(
                          child: EffectDial(
                            key: const ValueKey('bass-dial'),
                            label: 'Bass Boost',
                            value: bass,
                            enabled:
                                enabled && !applying && data['bass'] == true,
                            onChanged: (value) => setState(() => bass = value),
                            onChangeEnd: (value) {
                              bass = value;
                              commit();
                            },
                          ),
                        ),
                        const SizedBox(width: 22),
                        Expanded(
                          child: EffectDial(
                            key: const ValueKey('surround-dial'),
                            label: 'Surround\nBoost',
                            value: surround,
                            enabled:
                                enabled &&
                                !applying &&
                                data['virtualizer'] == true,
                            onChanged: (value) =>
                                setState(() => surround = value),
                            onChangeEnd: (value) {
                              surround = value;
                              commit();
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
