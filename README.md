# قرآن إقراء

مصحف كامل بتلاوات، صفحاته من `quran_lib` (الـ Flutter SDK بتاعنا). أندرويد وiOS، والعربية هي اللغة الافتراضية.

## التشغيل

Flutter 3.50.0 (FVM):

```
fvm flutter run
fvm flutter test
```

## تحديث الـ SDK لما الروايات والبراويز تنزل

1. في `pubspec.yaml` غيّر `ref` بتاع `quran_lib` للإصدار الجديد، وبعدها `fvm flutter pub get`.
2. في `lib/sdk/quran_lib_sdk.dart` (الملف الوحيد اللي يعرف الـ SDK):
   - ضيف الروايات الجديدة في `_versions`. أي رواية فيها بتتفتح للاختيار بدل "قريبًا".
   - خلّي `supportsFrames` بـ `true`، ومرّر `suraFrame` و`pageBorder` و`pageBorderColor` في `pages`.
   - خلّي `index` يطلب فهرس الرواية نفسها.
3. التلاوات أرقام آياتها على عدّ حفص. الرواية اللي عدّها مختلف صوتها مقفول لحد ما يبقى فيه جدول يربط العدّين (`playsRecitations` في `lib/mushaf/riwaya.dart`).

**مطلوب من الـ SDK كمان:** `errorWordLocations` بيلوّن حروف الكلمة، وده ما بيظهرش في مصحف التجويد لأن ألوان حروفه جوه الخط. محتاج خلفية بلون `errorHighlightColor` ورا الكلمة في `_paintHighlights`. لحد ما تتضاف، الخطأ على مصحف التجويد بيتسجّل ويظهر في تاب الأخطاء وبالضغط على الكلمة، من غير تلوين.

## التلاوات وصور القراء

`docs/reciters-audio.xlsx` فيه كل تلاوة: ملف ZIP للتنزيل، وخانة لرابطها على سيرفرنا، وخانة لصورة القارئ. الروابط الجديدة بتتكتب في `lib/audio/reciters.dart`:

```dart
Reciter('Husary_128kbps', '...', '...',
  audio: 'https://example.com/audio/husary', // فولدر فيه 001001.mp3 ...
  image: 'https://example.com/images/husary.jpg'),
```

من غير `audio` التلاوة من everyayah.com، ومن غير `image` بتظهر الحروف الأولى. الـ `id` ما يتغيّرش عشان السور المحمّلة عند المستخدم.

## الأخطاء

أحكام التجويد وأقسامها في `lib/library/tajweed.dart`. الـ `id` بيتحفظ عند المستخدم فما يتغيّرش.

## رابط الآيفون في المشاركة

لما التطبيق ينزل على App Store، اكتب رقمه في `appStoreId` في `lib/app/links.dart`.

## الأماكن المهمة

| المجلد | فيه إيه |
|---|---|
| `lib/sdk/` | الربط مع `quran_lib` |
| `lib/mushaf/` | الروايات والفهرس والبحث وإعدادات المصحف |
| `lib/audio/` | القراء والتشغيل والتكرار والتنزيل |
| `lib/library/` | المرجعيات والتصنيفات وأخطاء التجويد |
| `lib/screens/` | الشاشات |
| `tool/icons/` | رسم الأيقونة. `python tool/icons/install.py` بيطلّع كل المقاسات |

## قبل النشر

- مراجعة شروط استخدام التلاوات من everyayah.com.
- توقيع نسخة الـ release.
