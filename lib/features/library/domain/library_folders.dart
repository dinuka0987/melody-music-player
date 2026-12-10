/// New folder selections hide that folder and its children, not similarly
/// named siblings. Relative rules from older settings remain compatible.
bool isExcludedFolder(String folder, Iterable<String> exclusions) {
  String normalize(String value) => value
      .replaceAll('\\', '/')
      .trim()
      .replaceFirst(RegExp(r'/+$'), '')
      .toLowerCase();
  final path = normalize(folder);
  return exclusions.any((value) {
    final rule = normalize(value);
    if (rule.isEmpty) return false;
    if (!rule.startsWith('/')) return path.contains(rule);
    return path == rule || path.startsWith('$rule/');
  });
}
