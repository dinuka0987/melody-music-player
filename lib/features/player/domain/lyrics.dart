class LyricLine {
  final Duration time;
  final String text;
  const LyricLine(this.time, this.text);
}

List<LyricLine> parseLrc(String text) {
  final lines = <LyricLine>[];
  final pattern = RegExp(r'\[(\d+):(\d{2})(?:[.:](\d{1,3}))?\]');
  final offsetMatch = RegExp(r'\[offset:([+-]?\d+)\]').firstMatch(text);
  final offset = int.tryParse(offsetMatch?.group(1) ?? '') ?? 0;
  for (final line in text.split('\n')) {
    final matches = pattern.allMatches(line).toList();
    if (matches.isEmpty) {
      continue;
    }
    final content = line.substring(matches.last.end).trim();
    for (final match in matches) {
      final fraction = (match.group(3) ?? '').padRight(3, '0');
      lines.add(
        LyricLine(
          Duration(
            milliseconds:
                int.parse(match.group(1)!) * 60000 +
                int.parse(match.group(2)!) * 1000 +
                (int.tryParse(fraction) ?? 0) +
                offset,
          ),
          content,
        ),
      );
    }
  }
  lines.sort((a, b) => a.time.compareTo(b.time));
  return lines;
}

int activeLyric(List<LyricLine> lines, Duration position) {
  var low = 0, high = lines.length - 1, result = -1;
  while (low <= high) {
    final mid = (low + high) ~/ 2;
    if (lines[mid].time <= position) {
      result = mid;
      low = mid + 1;
    } else {
      high = mid - 1;
    }
  }
  return result;
}
