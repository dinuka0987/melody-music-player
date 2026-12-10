Uri browserAddress(String input) {
  final value = input.trim();
  if (value.isEmpty) {
    throw const FormatException('Enter a website or search term.');
  }
  if (RegExp(r'^(?:localhost|[^:/\s]+\.[^:/\s]+):\d+(?:/|$)').hasMatch(value)) {
    final address = Uri.tryParse('https://$value');
    if (address != null &&
        address.host.isNotEmpty &&
        address.userInfo.isEmpty) {
      return address;
    }
    throw const FormatException('This website address is invalid.');
  }
  final parsed = Uri.tryParse(value);
  if (parsed != null && parsed.hasScheme) {
    if (!['http', 'https'].contains(parsed.scheme) ||
        parsed.host.isEmpty ||
        parsed.userInfo.isNotEmpty) {
      throw const FormatException('Use an HTTP or HTTPS website address.');
    }
    return parsed;
  }
  if (!value.contains(RegExp(r'\s')) &&
      (value.split('/').first.contains('.') ||
          value.startsWith('localhost:'))) {
    final address = Uri.tryParse('https://$value');
    if (address != null &&
        address.host.isNotEmpty &&
        address.userInfo.isEmpty) {
      return address;
    }
  }
  return Uri.https('duckduckgo.com', '/', {'q': value});
}

String downloadBytes(int bytes) {
  if (bytes < 0) return 'Unknown size';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
}
