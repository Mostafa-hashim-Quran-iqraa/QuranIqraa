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
| `MANAGE_EXTERNAL_STORAGE` | "صورة القفل الحالية": قراية الصورة اللي على شاشة القفل، من أندرويد 13. بيفتح صفحة "كل الملفات" في الإعدادات بعد شرح في التطبيق. **محتاج موافقة جوجل، شوف تحت** |
| `READ_MEDIA_IMAGES` | نفس السبب، ومن غيره الصورة ما بتتقريش على HONOR. **محتاج إقرار برضه** |
| `READ_EXTERNAL_STORAGE` | نفس السبب، لحد أندرويد 12 بس |
| `SET_WALLPAPER` | الآية على خلفية شاشة القفل، ولما المستخدم يدوس الزرار بس. ما بيسألش المستخدم |
| `POST_NOTIFICATIONS` | الآية في إشعار صامت. بيتطلب لما المستخدم يختار الطريقة دي بس |
| `RECEIVE_BOOT_COMPLETED` | تكملة تغيير الآية بعد إعادة التشغيل. ما بيسألش المستخدم |

الصورة سواء من الاستوديو أو من شاشة القفل ما بتخرجش من الموبايل، فإجابات Data safety زي ما هي.

**قبل الرفع: صلاحيات صورة القفل ممكن ترفض التطبيق.** جوجل بيطلب إقرار (Permissions declaration) لـ "All files access" ولـ "Photo and video permissions". الاستخدامات المسموحة لكل الملفات زي إدارة الملفات والنسخ الاحتياطي، والخلفيات مش منها. النص للإقرار:

```text
The user can place a Quran ayah on their current lock screen picture. Android gives no other way to read that picture: WallpaperManager.getWallpaperFile() needs this permission from Android 13, and MediaStore and the photo picker cannot return it. It is asked for only when the user presses "My lock picture now", after an explanation, and is used for that one call. No other file is opened, and nothing leaves the device.
```

لو جوجل رفض: امسح سطور `MANAGE_EXTERNAL_STORAGE` و`READ_MEDIA_IMAGES` و`READ_EXTERNAL_STORAGE` من `AndroidManifest.xml`. ساعتها زرار "صورة القفل الحالية" بيختفي لوحده، واختيار صورة من الاستوديو بيفضل شغال.

## الرفع

1. Release > Testing > Internal testing: ارفع ملف الـ AAB وجرّبه من المتجر على موبايلك الأول.
2. فعّل Play App Signing لما يعرضه عليك.
3. Store listing: النصوص من `LISTING.md`، والصور من `icon-512.png` و`feature-graphic-ar.png` و`screenshots/`.
4. لو الحساب شخصي ومعمول بعد 13 نوفمبر 2023، لازم اختبار مغلق بـ 12 شخص لمدة 14 يوم متواصلة قبل النشر العام.
5. بعد النجاح انقل الإصدار لـ Production.

كل رفع جديد: ارفع اسم الإصدار (اللي بيظهر على جوجل) والرقم اللي بعد `+` مع بعض في `pubspec.yaml`، زي `1.3.0+6` وبعدها `1.3.1+7`. السكريبت بيرفض يبني لو واحد منهم متغيّرش، والنسخ اللي اتبنت مكتوبة في `store/versions.txt`.
