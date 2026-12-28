import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // Google Play refused 1.4.0 for these: the photo picker does without them.
  test('the app asks for none of the phone\'s photos or files', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    for (final broad in ['EXTERNAL_STORAGE', 'READ_MEDIA_']) {
      expect(manifest, isNot(contains(broad)));
    }
    for (final said in ['lib/app/privacy.dart', 'store/privacy-policy.html']) {
      final text = File(said).readAsStringSync();
      expect(text, isNot(contains('كل الملفات')), reason: said);
      expect(text, isNot(contains('All files access')), reason: said);
    }
  });
}
