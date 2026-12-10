import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/melody_icons.dart';

class SettingsPage extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final List<Widget>? actions;
  const SettingsPage({
    super.key,
    required this.title,
    required this.children,
    this.actions,
  });
  @override
  Widget build(BuildContext context) => PageFrame(
    title: title,
    actions: actions,
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: children,
    ),
  );
}

class SettingsGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const SettingsGroup({super.key, required this.title, required this.children});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        Material(
          color: scheme.surfaceContainerLow,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: scheme.outlineVariant, width: .5),
          ),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: .5,
                    indent: 16,
                    endIndent: 16,
                    color: scheme.outlineVariant,
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class SettingsLink extends StatelessWidget {
  final String title;
  final String? subtitle;
  final MelodyGlyph? icon;
  final VoidCallback? onTap;
  const SettingsLink({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    leading: icon == null
        ? null
        : Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondary
                  .withValues(alpha: .1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: MelodyIcon(
              icon!,
              color: Theme.of(context).colorScheme.secondary,
              size: 21,
            ),
          ),
    title: Text(
      title,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    ),
    subtitle: subtitle == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              subtitle!,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
    trailing: const MelodyIcon(MelodyGlyph.forward, size: 18),
    onTap: onTap,
  );
}

class SettingsToggle extends StatelessWidget {
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  const SettingsToggle({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    title: Text(
      title,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    ),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        subtitle,
        style: TextStyle(
          fontSize: 12,
          height: 1.4,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
    value: value,
    onChanged: onChanged,
  );
}

class SettingsChoice<T> extends StatelessWidget {
  final String title;
  final T value;
  final Map<T, String> choices;
  final Future<void> Function(T) onChanged;
  const SettingsChoice({
    super.key,
    required this.title,
    required this.value,
    required this.choices,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) => SettingsLink(
    title: title,
    subtitle: choices[value] ?? choices.values.first,
    onTap: () async {
      final selected = await showModalBottomSheet<T>(
        context: context,
        showDragHandle: true,
        useSafeArea: true,
        isScrollControlled: true,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .75,
        ),
        builder: (sheet) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                for (final choice in choices.entries)
                  Semantics(
                    checked: choice.key == value,
                    inMutuallyExclusiveGroup: true,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 5,
                      ),
                      title: Text(
                        choice.value,
                        style: const TextStyle(fontSize: 16),
                      ),
                      trailing: MelodyIcon(
                        choice.key == value
                            ? MelodyGlyph.radio
                            : MelodyGlyph.radioOff,
                        size: 21,
                        color: choice.key == value
                            ? Theme.of(sheet).colorScheme.primary
                            : Theme.of(sheet).colorScheme.onSurfaceVariant,
                      ),
                      onTap: () => Navigator.pop(sheet, choice.key),
                    ),
                  ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      );
      if (selected != null && context.mounted) await onChanged(selected);
    },
  );
}
