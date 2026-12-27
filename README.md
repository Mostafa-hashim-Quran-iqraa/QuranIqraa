# مصحف إقراء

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

## البحث بالصوت

الموديل (`obadx/muaalem-fastconformer-base-v1`، 121 ميجا) بينزل أول مرة المستخدم يفتح الميزة، وبعدها كله على الموبايل.

- الموديل على سيرفرنا: ارفع الملفين بنفس الاسمين، وغيّر `voiceModelUrl` في `lib/voice/voice_model_cubit.dart`.
- `assets/voice/hafs.txt` فيه أصوات كل آية ونهاية كل كلمة، وبيتعمل بـ `tool/voice_index.py`. الموديل بيعرف حفص بس، وباقي الروايات بيظهر عليها "قريبًا" (`understandsVoice` في `lib/mushaf/riwaya.dart`).
- رخصة الموديل (`assets/voice/QML-LICENSE.txt`) بتلزمنا: التنبيه يظهر قبل أول استخدام ويفضل موجود في الإعدادات بنفس نصه، ومفيش أي إعلانات في التطبيق، ولو الميزة بقت بفلوس يبقى فيه طريق مجاني لغير القادر.

## المراجعة بالصوت

زرار المايك في صفحة المصحف. الكود: `lib/voice/recitation_follower.dart` (متابعة القارئ والحكم على الكلمة)، `lib/voice/review_cubit.dart` (الصفحة والإخفاء وتسجيل الأخطاء)، `lib/screens/review_bar.dart`.

- محتاجة نسخة 1.3.0 من الـ SDK (`hiddenWordLocations` و`focusedWordLocation` و`errorBackgroundColor`).
- الأخطاء اللي بتتعلّم: حركة أو حرف أو كلمة ناقصة، الإخفاء، غنّة النون المشددة، والمدود المتصل والمنفصل واللازم. القلقلة لأ، لأن واحدة من كل خمسة فيها كانت غلط.
- الأخطاء بتتسجّل في تاب الأخطاء بعلامة "تلقائي". ولو القارئ أعاد الكلمة صح في نفس المراجعة، بتتحسب مصحّحة.
- الأرقام وطريقة القياس في `docs/superpowers/specs/2026-12-26-voice-design.md`.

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
- نشر صفحة سياسة الخصوصية `store/privacy-policy.html` على لينك عام.
- توقيع نسخة Google Play وبناؤها: `tool/release/make-key.ps1`. النصوص والصور في `store/`.
