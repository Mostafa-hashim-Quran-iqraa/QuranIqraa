import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The app speaks standard Arabic: none of these belongs to it.
const _colloquial = [
  'مش', 'بس', 'دلوقتي', 'عشان', 'علشان', 'اللي', 'لسه', 'مفيش', 'مافيش', //
  'ده', 'دي', 'كده', 'زي', 'بتاع', 'بتاعك', 'تاني', 'تانية', 'كمان', 'أكتر',
  'عايز', 'إيه', 'أنهي', 'وانت', 'إحنا', 'حد', 'لوحدها', 'لوحدنا', 'دافي',
  'الموبايل', 'موبايلك', 'المايك', 'اللينك', 'البلاير', 'السيرفر', 'الجاي',
  'الجاية', 'نتايج', 'الرسايل', 'مقفول', 'مقفولة', 'اختار', 'كمّل', 'الاستوديو',
];

void main() {
  test('every text of the app is in standard Arabic', () {
    final texts = [
      for (final folder in ['lib', 'android/app/src/main'])
        ...Directory(folder)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => RegExp(r'\.(dart|kt|xml)$').hasMatch(f.path)),
      for (final folder in ['adhkar', 'stories', 'tajweed'])
        ...Directory('assets/$folder').listSync().whereType<File>(),
      File('store/LISTING.md'),
      File('store/privacy-policy.html'),
    ];
    final words = RegExp('[\u0621-\u0652]+');
    // "بيتفتح", "ما بنوصلّهاش", "هتتغيّر", "اتسجّل".
    final verbs = RegExp(
      r'^و?(بيت(?=.)|بتت|بين(?!$|ه|ك|نا|ي)|بنج|هتت|هيت|اتس|اتحذ|اتصحّ|اتطب|اتنس|اتغي|اتقف)',
    );
    final found = [
      for (final file in texts)
        for (final word in words.allMatches(file.readAsStringSync()))
          if (_colloquial.contains(word[0]) || verbs.hasMatch(word[0]!))
            '${file.path}: ${word[0]}',
    ];
    expect(found, isEmpty);
  });
}
