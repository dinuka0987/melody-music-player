import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

/// Generates audible PCM files for device QA. These are never application assets.
Future<void> main(List<String> args) async {
  final dir = Directory(args.isEmpty ? 'build/test-fixtures' : args.first);
  await dir.create(recursive: true);
  for (var track = 0; track < 2; track++) {
    const rate = 16000, samples = rate * 90;
    final data = ByteData(44 + samples * 2);
    void tag(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        data.setUint8(offset + i, value.codeUnitAt(i));
      }
    }

    tag(0, 'RIFF');
    data.setUint32(4, 36 + samples * 2, Endian.little);
    tag(8, 'WAVE');
    tag(12, 'fmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, 1, Endian.little);
    data.setUint32(24, rate, Endian.little);
    data.setUint32(28, rate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    tag(36, 'data');
    data.setUint32(40, samples * 2, Endian.little);
    for (var i = 0; i < samples; i++) {
      data.setInt16(
        44 + i * 2,
        (sin(2 * pi * (track == 0 ? 220 : 330) * i / rate) * 400).round(),
        Endian.little,
      );
    }
    final file = File('${dir.path}/Melody verification ${track + 1}.wav');
    await file.writeAsBytes(data.buffer.asUint8List());
    stdout.writeln(file.absolute.path);
  }
}
