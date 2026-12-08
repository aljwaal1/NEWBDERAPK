import 'dart:async';
import 'dart:io';

import 'package:badr_world_native/recording_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:badr_world_native/main.dart';

void main() {
  late Directory folder;
  late File previous;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('badr-synthetic');
    previous = File('${folder.path}/existing.m4a');
    await previous.writeAsBytes([1, 2, 3]);
  });

  tearDown(() => folder.delete(recursive: true));

  test(
    'stop without a recording or for another lesson cannot award a save',
    () async {
      final calls = <String>[];
      final session = RecordingSession((method, path) async {
        calls.add(method);
        return true;
      });
      expect(await session.finish('lesson'), isFalse);
      expect(calls, isEmpty);
      await session.begin('lesson', () => previous);
      expect(await session.finish('other'), isFalse);
      expect(calls, ['ensurePermission', 'start']);
      await session.cancel();
    },
  );

  test(
      'failed or empty native finalization preserves the previously saved recording',
      () async {
    final session = RecordingSession((method, path) async => method != 'stop');
    await session.begin('lesson', () => previous);
    expect(await session.finish('lesson'), isFalse);
    expect(await previous.readAsBytes(), [1, 2, 3]);
    expect(session.phase, RecordingPhase.idle);
  });

  test(
    'commits a synthetic nonempty clip once even with a double tap',
    () async {
      final stopping = Completer<bool>();
      final session = RecordingSession((method, path) async {
        if (method == 'start') await File(path!).writeAsBytes([4, 5, 6, 7]);
        if (method == 'stop') return stopping.future;
        return true;
      });
      await session.begin('lesson', () => previous);
      final first = session.finish('lesson');
      expect(await session.finish('lesson'), isFalse);
      stopping.complete(true);
      expect(await first, isTrue);
      expect(await previous.readAsBytes(), [4, 5, 6, 7]);
    },
  );

  test(
    'leaving while permission is pending does not start the microphone',
    () async {
      final allowed = Completer<bool>();
      final calls = <String>[];
      final session = RecordingSession((method, path) async {
        calls.add(method);
        if (method == 'ensurePermission') return allowed.future;
        return true;
      });
      final starting = session.begin('lesson', () => previous);
      await session.cancel();
      allowed.complete(true);
      await starting;
      expect(calls, ['ensurePermission', 'cancel']);
      expect(await previous.readAsBytes(), [1, 2, 3]);
      expect(session.phase, RecordingPhase.idle);
    },
  );
  testWidgets(
      'lesson never offers stop until microphone is live, even on a narrow Arabic screen',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 680));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final phase = ValueNotifier(RecordingPhase.idle);
    final saved = <String>{};
    int stops = 0;
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(1.4)),
          child: child!,
        ),
      ),
      home: ItemPage(
        item: const LearnItem('synthetic', '🐻', 'بدر', 'Badr', 'مثال'),
        color: Colors.indigo,
        recordedItems: saved,
        learned: false,
        onArabic: (_) async {},
        onEnglish: (_) async {},
        onRecord: (_) async {},
        onStop: (item) async {
          stops++;
          saved.add(item.id);
          phase.value = RecordingPhase.idle;
        },
        onLearned: (_) {},
        recordingPhase: phase,
        onLeave: (_) {},
      ),
    ));
    expect(find.textContaining('إيقاف وحفظ'), findsNothing);
    phase.value = RecordingPhase.starting;
    await tester.pump();
    final pending =
        find.widgetWithText(FilledButton, '🎙️ جارٍ فتح الميكروفون…');
    expect(tester.widget<FilledButton>(pending).onPressed, isNull);
    phase.value = RecordingPhase.recording;
    await tester.pump();
    final stop = find.widgetWithText(FilledButton, '⏹️ إيقاف وحفظ');
    expect(tester.getBottomRight(stop).dy, lessThanOrEqualTo(680));
    expect(tester.getTopLeft(stop).dy, greaterThanOrEqualTo(0));
    await tester.tap(stop);
    await tester.pump();
    expect(stops, 1);
    expect(find.textContaining('صوت محفوظ'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    phase.dispose();
  });
}
