# خطوات Google Play Console

## قبل ما تبدأ

1. انشر `store/privacy-policy.html` على لينك عام في موقع إقراء. جوجل بتطلب لينك، والملف لوحده مش كفاية.
2. شغّل `tool/release/make-key.ps1`. بيعمل مفتاح التوقيع بباسورد تكتبه إنت، ويبني الملف في `release/google-play/`.
3. احتفظ بنسخة من `android/upload-keystore.jks` و`android/key.properties` والباسورد بعيد عن الجهاز ده، وما ترفعهمش على GitHub.

## إنشاء التطبيق

| الخانة | الإجابة |
|---|---|
| الاسم | مصحف إقراء |
| اللغة الأساسية | العربية |
| النوع | App، مجاني |
| رقم التطبيق (package) | `com.iqraa.quran`، وما ينفعش يتغيّر بعد أول رفع |
| التصنيف | Books & Reference |
| إيميل التواصل | `iqraamobileapp@gmail.com` (نفس إيميل تطبيق إقراء على المتجر، راجعه) |
| الموقع | https://quraniqraa.com |

## App content

| القسم | الإجابة | السبب |
|---|---|---|
| Privacy policy | لينك الصفحة اللي نشرتها | التطبيق بيستخدم المايك |
| Ads | No | مفيش إعلانات |
| App access | كل المزايا متاحة من غير دخول | مفيش حسابات |
| Content rating | نوع التطبيق مرجعي، وكل الأسئلة No | مفيش عنف ولا محتوى من المستخدمين ولا شراء |
| Target audience | 13 سنة فأكبر | الأعمار الأقل ليها شروط سياسة العائلات |
| Data safety | لا يجمع بيانات ولا يشاركها | الصوت بيتحلّل على الموبايل وما بيخرجش منه |
| Government / Financial / Health | No | |
| Advertising ID | No | الإذن مش موجود في التطبيق |

## Foreground service

لو طلب تبرير `FOREGROUND_SERVICE_MEDIA_PLAYBACK` اختار Media playback، واكتب:

```text
The user starts a recitation of the Quran. It keeps playing with the screen off or in another app, with a media notification that pauses or stops it.
```

وممكن يطلب لينك فيديو قصير: شغّل تلاوة، اقفل الشاشة، وبيّن الإشعار وهو بيوقفها.

## الأذونات الجديدة في 1.4.0

| الإذن | ليه |
|---|---|
| `SET_WALLPAPER` | الآية على خلفية شاشة القفل، ولما المستخدم يدوس الزرار بس. ما بيسألش المستخدم |
| `POST_NOTIFICATIONS` | الآية في إشعار صامت. بيتطلب لما المستخدم يختار الطريقة دي بس |
| `RECEIVE_BOOT_COMPLETED` | تكملة تغيير الآية بعد إعادة التشغيل. ما بيسألش المستخدم |

الصورة اللي من الاستوديو ما بتخرجش من الموبايل، فإجابات Data safety زي ما هي.

**مفيش أذونات للصور ولا للملفات.** جوجل وقّفت 1.4.0 (رقم 7) بسبب `READ_MEDIA_IMAGES`، وكان فيها كمان `MANAGE_EXTERNAL_STORAGE`، فاتشالوا من 1.4.1. المستخدم بيختار الصورة من الاستوديو من غير إذن. ارفع 1.4.1 مكان رقم 7 في كل المسارات اللي هو فيها، وما تبعتش رقم 7 للمراجعة.

## الرفع

1. Release > Testing > Internal testing: ارفع ملف الـ AAB وجرّبه من المتجر على موبايلك الأول.
2. فعّل Play App Signing لما يعرضه عليك.
3. Store listing: النصوص من `LISTING.md`، والصور من `icon-512.png` و`feature-graphic-ar.png` و`screenshots/`.
4. لو الحساب شخصي ومعمول بعد 13 نوفمبر 2023، لازم اختبار مغلق بـ 12 شخص لمدة 14 يوم متواصلة قبل النشر العام.
5. بعد النجاح انقل الإصدار لـ Production.

كل رفع جديد: ارفع اسم الإصدار (اللي بيظهر على جوجل) والرقم اللي بعد `+` مع بعض في `pubspec.yaml`، زي `1.3.0+6` وبعدها `1.3.1+7`. السكريبت بيرفض يبني لو واحد منهم متغيّرش، والنسخ اللي اتبنت مكتوبة في `store/versions.txt`.
