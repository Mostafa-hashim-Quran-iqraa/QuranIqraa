import 'dart:ui';

import 'package:share_plus/share_plus.dart';

import 'strings.dart';

const _playStore = 'https://play.google.com/store/apps/details?id=';
const _appStore = 'https://apps.apple.com/app/id';

/// This app on the two stores.
const androidLink = '${_playStore}com.iqraa.quran';

/// The number in the app's App Store link. Null until it is there.
const String? appStoreId = null;

const iqraaSite = 'https://quraniqraa.com';

/// The company's other apps: Android, then iOS.
const iqraaApps = [
  (
    nameAr: 'إقراء',
    nameEn: 'Iqraa',
    aboutAr: 'تعلّم القرآن مع معلمين مجازين',
    aboutEn: 'Learn the Quran with certified teachers',
    android: '${_playStore}iqraa.student',
    ios: '${_appStore}1459369199',
  ),
  (
    nameAr: 'القرآن مباشر',
    nameEn: 'Quran Mobasher',
    aboutAr: 'جلسات قرآن مباشرة',
    aboutEn: 'Live Quran sessions',
    android: '${_playStore}maknoon.student',
    ios: '${_appStore}1602922387',
  ),
  (
    nameAr: 'تعاهد',
    nameEn: 'Taahod',
    aboutAr: 'تعاهد القرآن ومراجعته',
    aboutEn: 'Keep up your Quran review',
    android: '${_playStore}com.taahod',
    ios: '${_appStore}6472090167',
  ),
];

/// [origin] is the button's place, which the iPad asks for.
Future<void> shareApp(S s, Rect? origin) => SharePlus.instance.share(
  ShareParams(
    text: [
      s.shareAppText,
      '${s.forAndroid}: $androidLink',
      if (appStoreId case final id?) '${s.forIphone}: $_appStore$id',
    ].join('\n'),
    sharePositionOrigin: origin,
  ),
);
