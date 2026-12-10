import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/services/serial_executor.dart';

void main() {
  test(
    'Concurrent requests execute in order and preserve caller results',
    () async {
      final executor = SerialExecutor();
      final gate = Completer<void>();
      final events = <String>[];
      final first = executor.run(() async {
        events.add('first-start');
        await gate.future;
        events.add('first-end');
        return 1;
      });
      final second = executor.run(() async {
        events.add('second');
        return 2;
      });
      await Future<void>.delayed(Duration.zero);
      expect(events, ['first-start']);
      gate.complete();
      expect(await Future.wait([first, second]), [1, 2]);
      expect(events, ['first-start', 'first-end', 'second']);
      await executor.idle;
    },
  );

  test(
    'Failure reaches its caller and subsequent requests still run',
    () async {
      final executor = SerialExecutor();
      final failed = executor.run<void>(
        () async => throw StateError('decoder'),
      );
      final assertion = expectLater(failed, throwsStateError);
      final next = executor.run(() async => 'recovered');
      await assertion;
      expect(await next, 'recovered');
      await executor.idle;
    },
  );
}
