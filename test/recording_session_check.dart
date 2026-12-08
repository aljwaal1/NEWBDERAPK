import 'dart:async';
import 'dart:io';

import '../lib/recording_session.dart';

void require(bool value) {
  if (!value) throw StateError('Recording contract failed');
}

Future<void> main() async {
  final dir = await Directory.systemTemp.createTemp('badr-test');
  try {
    final file = await File('${dir.path}/saved.m4a').writeAsBytes([1, 2, 3]);
    final permission = Completer<bool>();
    final calls = <String>[];
    final abandoned = RecordingSession((method, path) async {
      calls.add(method);
      return method == 'ensurePermission' ? await permission.future : true;
    });
    require(!await abandoned.finish('a') && calls.isEmpty);
    final beginning = abandoned.begin('a', () => file);
    await abandoned.cancel();
    permission.complete(true);
    require(!await beginning);
    require(calls.join(',') == 'ensurePermission,cancel');
    require((await file.readAsBytes()).join() == '123');

    final finishing = Completer<bool>();
    final session = RecordingSession((method, path) async {
      if (method == 'start') await File(path!).writeAsBytes([4, 5, 6]);
      return method == 'stop' ? await finishing.future : true;
    });
    require(await session.begin('a', () => file));
    require(!await session.finish('different'));
    final saved = session.finish('a');
    require(!await session.finish('a'));
    finishing.complete(true);
    require(await saved);
    require((await file.readAsBytes()).join() == '456');

    final failure = RecordingSession((method, path) async => method != 'stop');
    require(await failure.begin('a', () => file));
    require(!await failure.finish('a'));
    require((await file.readAsBytes()).join() == '456');
    print(
      'Passed: idle, cancellation, wrong lesson, duplicate stop, atomic save, failed save.',
    );
  } finally {
    await dir.delete(recursive: true);
  }
}
