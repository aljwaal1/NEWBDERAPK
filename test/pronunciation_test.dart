import 'package:badr_world_native/main.dart';
import 'package:badr_world_native/pronunciation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
      'every learning item gets a vocalized Arabic target, including corn and letters',
      () {
    expect(allItems.map((item) => item.id).toSet(),
        badrArabicReadings.keys.toSet());
    expect(badrArabicReadings['corn'], 'ذُرَة');
    expect(badrArabicReadings['alef'], 'أَلِف');
    expect(badrArabicLesson('baa', 'باء', 'باء مثل بدر.'),
        'بَاء. بَاء مِثْل بَدْر.');
  });

  test(
      'spoken Arabic uses MSA preference, slower rate, and exact fully marked payload',
      () async {
    final calls = <(String, Object)>[];
    expect(
        await playBadrTts(
          'ذُرَة',
          arabic: true,
          current: () => true,
          invoke: (method, argument) async {
            calls.add((method, argument));
            return method == 'setLanguage' && argument == 'ar-SA' ? 0 : 1;
          },
        ),
        isTrue);
    expect(calls, [
      ('setLanguage', 'ar-SA'),
      ('setLanguage', 'ar'),
      ('setSpeechRate', 0.46),
      ('speak', 'ذُرَة'),
    ]);
  });

  test('Arabic falls back in the supported ar-SA, ar, ar-EG, ar-AE order',
      () async {
    final attempted = <Object>[];
    expect(
        await playBadrTts(
          'بَاء',
          arabic: true,
          current: () => true,
          invoke: (method, argument) async {
            if (method != 'setLanguage') return 1;
            attempted.add(argument);
            return argument == 'ar-AE' ? 1 : 0;
          },
        ),
        isTrue);
    expect(attempted, ['ar-SA', 'ar', 'ar-EG', 'ar-AE']);
  });

  test('an interrupted request never sends native speak after a wait',
      () async {
    var current = true;
    final calls = <String>[];
    expect(
        await playBadrTts(
          'أَلِف',
          arabic: true,
          current: () => current,
          invoke: (method, argument) async {
            calls.add(method);
            if (method == 'setSpeechRate') current = false;
            return 1;
          },
        ),
        isFalse);
    expect(calls, ['setLanguage', 'setSpeechRate']);
  });

  testWidgets(
      'generated counts use 1234 and stay left to right inside an Arabic panel',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: ProgressCard('⭐', 'النجوم', 1234)),
      ),
    ));
    final count = find.text('1234');
    expect(count, findsOneWidget);
    expect(find.text('١٢٣٤'), findsNothing);
    expect(Directionality.of(tester.element(count)), TextDirection.ltr);
  });
}
