/// Vocalized MSA targets only. Keep the visible teaching labels, IDs and
/// previously recorded clips unchanged.
const badrArabicReadings = <String, String>{
  'lion': 'أَسَد',
  'tiger': 'نَمِر',
  'elephant': 'فِيل',
  'giraffe': 'زَرَافَة',
  'monkey': 'قِرْد',
  'rabbit': 'أَرْنَب',
  'horse': 'حِصَان',
  'cat': 'قِطَّة',
  'apple': 'تُفَّاحَة',
  'banana': 'مَوْز',
  'orange': 'بُرْتُقَال',
  'grapes': 'عِنَب',
  'watermelon': 'بِطِّيخ',
  'carrot': 'جَزَر',
  'corn': 'ذُرَة',
  'strawberry': 'فَرَاوِلَة',
  'car': 'سَيَّارَة',
  'bus': 'حَافِلَة',
  'train': 'قِطَار',
  'plane': 'طَائِرَة',
  'ship': 'سَفِينَة',
  'bike': 'دَرَّاجَة',
  'rocket': 'صَارُوخ',
  'ambulance': 'سَيَّارَةُ إِسْعَاف',
  'alef': 'أَلِف',
  'baa': 'بَاء',
  'taa': 'تَاء',
  'jeem': 'جِيم',
  'seen': 'سِين',
  'meem': 'مِيم',
  'noon': 'نُون',
  'yaa': 'يَاء',
  'n0': 'صِفْر',
  'n1': 'وَاحِد',
  'n2': 'اِثْنَان',
  'n3': 'ثَلَاثَة',
  'n4': 'أَرْبَعَة',
  'n5': 'خَمْسَة',
  'n6': 'سِتَّة',
  'n10': 'عَشَرَة',
  'red': 'أَحْمَر',
  'blue': 'أَزْرَق',
  'green': 'أَخْضَر',
  'yellow': 'أَصْفَر',
  'circle': 'دَائِرَة',
  'square': 'مُرَبَّع',
  'triangle': 'مُثَلَّث',
  'star': 'نَجْمَة',
};

const _badrArabicHints = <String, String>{
  'alef': 'أَلِف مِثْل أَسَد.',
  'baa': 'بَاء مِثْل بَدْر.',
  'taa': 'تَاء مِثْل تُفَّاحَة.',
  'jeem': 'جِيم مِثْل جَمَل.',
  'seen': 'سِين مِثْل سَمَكَة.',
  'meem': 'مِيم مِثْل مَوْز.',
  'noon': 'نُون مِثْل نَمِر.',
  'yaa': 'يَاء فِي كَلِمَة يَد.',
  'corn': 'الذُّرَةُ صَفْرَاءُ وَلَذِيذَة.',
};

String badrArabicWord(String id, String fallback) =>
    badrArabicReadings[id] ?? fallback;

String badrArabicLesson(String id, String fallback, String hint) =>
    '${badrArabicWord(id, fallback)}. ${_badrArabicHints[id] ?? hint}';

String badrDigits(int value) => value.toString();

/// Select an available device voice. No new remote speech provider is used.
Future<bool> playBadrTts(
  String text, {
  required bool arabic,
  required bool Function() current,
  required Future<Object?> Function(String method, Object argument) invoke,
}) async {
  final locales = arabic
      ? const ['ar-SA', 'ar', 'ar-EG', 'ar-AE', 'ar-JO']
      : const ['en-US', 'en-GB', 'en'];
  for (final locale in locales) {
    if (!current()) return false;
    try {
      final selected = await invoke('setLanguage', locale);
      if (!current()) return false;
      if (selected != 1 && selected != true) continue;
      await invoke('setSpeechRate', arabic ? 0.46 : 0.42);
      if (!current()) return false;
      await invoke('speak', text);
      return true;
    } catch (_) {
      // A device engine may reject an individual locale; try its next option.
    }
  }
  return false;
}
