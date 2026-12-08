import '../lib/pronunciation.dart';

void expect(bool condition) {
  if (!condition) throw StateError('Pronunciation contract failed');
}

Future<void> main() async {
  final calls = <(String, Object)>[];
  expect(await playBadrTts(
    badrArabicWord('corn', 'ذرة'),
    arabic: true,
    current: () => true,
    invoke: (method, argument) async {
      calls.add((method, argument));
      return argument == 'ar-SA' ? 0 : 1;
    },
  ));
  expect(calls.length == 4 && calls[0] == ('setLanguage', 'ar-SA'));
  expect(calls[1] == ('setLanguage', 'ar'));
  expect(calls[2] == ('setSpeechRate', 0.46));
  expect(calls[3] == ('speak', 'ذُرَة'));
  expect(badrArabicLesson('baa', 'باء', 'باء مثل بدر.') ==
      'بَاء. بَاء مِثْل بَدْر.');
  expect(badrDigits(1234) == '1234');

  final locales = <Object>[];
  expect(await playBadrTts(
    'بَاء',
    arabic: true,
    current: () => true,
    invoke: (method, argument) async {
      if (method != 'setLanguage') return 1;
      locales.add(argument);
      return argument == 'ar-AE' ? 1 : 0;
    },
  ));
  expect(locales.join(',') == 'ar-SA,ar,ar-EG,ar-AE');

  var active = true;
  var spoke = false;
  expect(!await playBadrTts(
    badrArabicWord('taa', 'تاء'),
    arabic: true,
    current: () => active,
    invoke: (method, argument) async {
      if (method == 'setSpeechRate') active = false;
      if (method == 'speak') spoke = true;
      return 1;
    },
  ));
  expect(!spoke);
  print(
      'Passed MSA language fallback, exact vocalized payload, pacing, cancellation, and ASCII counters.');
}
