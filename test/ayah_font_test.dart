import 'package:flutter_test/flutter_test.dart';
import 'package:quran_iqraa/mushaf/riwaya.dart';
import 'package:quran_iqraa/sdk/quran_lib_sdk.dart';

void main() {
  // Hafs has no text font of its own in quran_lib. Shubah's has all its marks,
  // and puts the open dammatan over the letter, not on it.
  test('the ayahs of every riwaya are in a font of quran_lib', () {
    final sdk = QuranLibSdk();
    const shubah = 'packages/quran_lib/QuranRiwayaShubah';
    expect(sdk.fontFamily(Riwaya.hafs), shubah);
    expect(sdk.fontFamily(Riwaya.hafsTajweed), shubah);
    expect(sdk.fontFamily(Riwaya.shubah), shubah);
    expect(sdk.fontFamily(Riwaya.warsh), 'packages/quran_lib/QuranRiwayaWarsh');
  });
}
