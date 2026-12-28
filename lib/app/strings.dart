import 'package:flutter/widgets.dart';

import '../audio/reciters.dart';
import '../home/phone_widgets.dart';
import '../library/mistake.dart';
import '../mushaf/mushaf_settings.dart';

/// The app's texts, Arabic beside English.
class S {
  const S(this.isArabic);

  factory S.of(BuildContext context) =>
      S(Localizations.localeOf(context).languageCode == 'ar');

  final bool isArabic;

  String _(String ar, String en) => isArabic ? ar : en;

  /// The name in the app's language of what has two.
  String name(String ar, String en) => isArabic || en.isEmpty ? ar : en;

  String get appName => _('مصحف إقراء', 'Mushaf Iqraa');
  String get retry => _('إعادة المحاولة', 'Try again');
  String get cancel => _('إلغاء', 'Cancel');
  String get delete => _('حذف', 'Delete');
  String get save => _('حفظ', 'Save');
  String get done => _('تم', 'Done');
  String get soon => _('قريبًا', 'Soon');
  String get back => _('رجوع', 'Back');
  String get close => _('إغلاق', 'Close');
  String get undo => _('تراجع', 'Undo');

  // Getting ready.
  String get preparing => _('بنجهّز المصحف', 'Preparing the Mushaf');
  String get preparingHint => _(
    'مرة واحدة بس، وبعدها المصحف بيفتح من غير إنترنت',
    'Only once. After that the Mushaf opens without a connection',
  );
  String get loadFailed =>
      _('تعذّر تحميل المصحف', 'The Mushaf could not be loaded');
  String get checkConnection => _(
    'اتأكد من الاتصال بالإنترنت وحاول تاني',
    'Check your connection and try again',
  );

  // Home.
  String get surahs => _('السور', 'Surahs');
  String get juzs => _('الأجزاء', 'Juz');
  String get bookmarks => _('المرجعيات', 'Bookmarks');
  String get continueReading => _('أكمل القراءة', 'Continue reading');
  String get startReading => _('ابدأ القراءة', 'Start reading');
  String get search => _('بحث', 'Search');
  String get searchHint =>
      _('سورة، أو كلمات من آية، أو 2:255', 'A surah, words, or 2:255');
  String get searchEmpty => _('مفيش نتايج', 'No results');
  String get searchStart => _(
    'اكتب اسم سورة، أو كلمات من آية، أو رقم صفحة',
    'Type a surah, words of an ayah, or a page number',
  );
  String results(int n) => _('$n نتيجة', n == 1 ? '1 result' : '$n results');

  // Search by voice.
  String get voiceSearch => _('البحث بالصوت', 'Search by voice');
  String get voiceStart => _('اقرأ من أي مكان', 'Recite from anywhere');
  String get voiceStartHint => _(
    'آية أو كام كلمة، والمصحف يفتح على مكانها',
    'An ayah or a few words, and the Mushaf opens there',
  );
  String get voiceOpening => _('ثانية واحدة…', 'One moment…');
  String get voiceMore => _('كمّل قراءة…', 'Go on reciting…');
  String get voiceMany =>
      _('الكلام ده في كذا موضع', 'These words are in several places');
  String get voiceManyHint =>
      _('كمّل قراءة، أو اختار الموضع', 'Go on reciting, or choose the place');
  String get voiceNothing => _('ما قدرناش نحدد المكان', 'Place not found');
  String get voiceNothingHint => _(
    'اقرأ كلمات أكتر، وقرّب الموبايل منك',
    'Recite more words, closer to the phone',
  );
  String get voiceFinish => _('خلّصت', 'Done');
  String get voiceAgain => _('اقرأ تاني', 'Recite again');
  String get voiceSoon => _(
    'البحث بالصوت شغّال على مصاحف حفص بس، وباقي الروايات قريبًا',
    'Search by voice works with the Hafs Mushafs. The other riwayat come soon',
  );
  String get voiceDownload =>
      _('محتاج تحميل لمرة واحدة', 'It needs one download');
  String voiceDownloadHint(int megabytes) => _(
    '$megabytes ميجا، وبعدها بيشتغل من غير إنترنت. صوتك ما بيخرجش من الموبايل',
    '$megabytes MB. After that it works without a connection. Your voice stays on the phone',
  );
  String get voiceDownloading => _('جاري التحميل', 'Downloading');
  String get voiceDownloadFailed => _(
    'التحميل ما كملش. اتأكد من الإنترنت، وهيكمّل من مكان ما وقف',
    'The download did not finish. Check the connection: it goes on from where it stopped',
  );
  String get voiceNotAllowed =>
      _('التطبيق محتاج إذن المايك', 'The app needs the microphone');
  String get voiceNotAllowedHint => _(
    'اسمح بالمايك من إعدادات الموبايل، وارجع تاني',
    "Allow it in the phone's settings, then come back",
  );
  String get voiceBusy =>
      _('المايك مش متاح دلوقتي', 'The microphone is not available');
  String get voiceBusyHint => _(
    'ممكن مكالمة أو تطبيق تاني بيستخدمه',
    'A call or another app may be using it',
  );
  String get voiceNotice =>
      _('تنبيه التعرّف على التلاوة', 'About understanding recitation');
  String get understood => _('فهمت', 'I understand');

  // The review by voice.
  String get review => _('مراجعة بالصوت', 'Review by voice');
  String get reviewSoon => _(
    'المراجعة بالصوت شغّالة على مصاحف حفص بس، وباقي الروايات قريبًا',
    'The review by voice works with the Hafs Mushafs. The other riwayat come soon',
  );
  String get reviewStart =>
      _('اقرأ من أي مكان في الصفحة', 'Recite from anywhere on the page');
  String get reviewFollowing => _('متابع معاك', 'Following you');
  String get reviewEnd => _('إنهاء المراجعة', 'End the review');
  String get hideAyahs => _('إخفاء الآيات', 'Hide the ayahs');
  String get showAyahs => _('إظهار الآيات', 'Show the ayahs');
  String get showWord => _('اظهر كلمة', 'Show a word');
  String get automatic => _('تلقائي', 'Automatic');
  String reviewMistakes(int n) => isArabic
      ? switch (n) {
          1 => 'خطأ واحد',
          2 => 'خطأين',
          <= 10 => '$n أخطاء',
          _ => '$n خطأ',
        }
      : n == 1
      ? '1 mistake'
      : '$n mistakes';
  String reviewDone(int n) => n == 0
      ? _('ما شاء الله، مفيش أخطاء اتسجّلت', 'No mistakes were marked')
      : _(
          'اتسجّل ${reviewMistakes(n)} في تاب الأخطاء',
          '${reviewMistakes(n)} marked in the Mistakes tab',
        );

  // As the model's licence words it. The Arabic one shows in every language.
  static const voiceNoticeAr =
      'هذا المعلّم القرآني نموذج ذكاء اصطناعي قد يخطئ؛ فهو للإعانة فقط ولا '
      'يُعتمد عليه، وليس بديلاً عن معلّمٍ مُتقِنٍ مُجاز؛ لأنّ القرآن لا يُؤخذ إلا '
      'بالمشافهة.';
  static const voiceNoticeEn =
      'This Quranic Teacher is an artificial-intelligence model that may make '
      'mistakes. It is intended for assistance only and must not be relied '
      'upon. It is not a replacement for a proficient, authorized teacher, '
      'because the Quran is only received through oral transmission '
      '(mushafahah).';
  String get jump => _('انتقال سريع', 'Jump to');
  String get byAyah => _('سورة وآية', 'Surah and ayah');
  String get byPage => _('صفحة', 'Page');
  String get go => _('انتقال', 'Go');
  String get surahSearch => _('ابحث عن سورة', 'Find a surah');
  String get surah => _('السورة', 'Surah');
  String get ayah => _('الآية', 'Ayah');
  String get makki => _('مكية', 'Makki');
  String get madani => _('مدنية', 'Madani');
  String ayahCount(int n) =>
      isArabic ? '$n ${n >= 3 && n <= 10 ? 'آيات' : 'آية'}' : '$n ayahs';
  String juz(int n) => _('الجزء $n', 'Juz $n');
  String hizb(int n) => _('الحزب $n', 'Hizb $n');
  String page(int n) => _('صفحة $n', 'Page $n');
  String place(String surah, int ayah) =>
      _('$surah، آية $ayah', '$surah, ayah $ayah');
  String surahName(String name) => _('سورة $name', 'Surah $name');

  // The home screen and the lock screen.
  String get homeAndLock =>
      _('الشاشة الرئيسية وشاشة القفل', 'Home and lock screen');
  String get widgets => _('الويدجيتس', 'Widgets');
  String get widgetsHint =>
      _('البلاير، وآية، وكمّل قراءتك', 'Player, ayah and continue reading');
  String widgetName(WidgetKind kind) => switch (kind) {
    WidgetKind.player => _('البلاير', 'Player'),
    WidgetKind.ayah => _('آية', 'Ayah'),
    WidgetKind.reading => _('كمّل قراءتك', 'Continue reading'),
  };
  String widgetStyle(WidgetStyle style) => switch (style) {
    WidgetStyle.green => _('أخضر', 'Green'),
    WidgetStyle.light => light,
    WidgetStyle.clear => _('شفاف', 'Clear'),
  };
  String get addWidget => _('أضف للشاشة الرئيسية', 'Add to the home screen');
  String get addWidgetSteps => _(
    'اضغط مطوّلًا على مكان فاضي في الشاشة الرئيسية، واختار "الويدجيتس"، وبعدها "مصحف إقراء".',
    'Press and hold an empty place on the home screen, choose "Widgets", then "Mushaf Iqraa".',
  );
  String get ayahChange => _('تغيير الآية', 'When the ayah changes');
  String ayahChangeName(AyahChange change) => switch (change) {
    AyahChange.fixed => _('ثابتة', 'Fixed'),
    AyahChange.daily => _('كل يوم', 'Every day'),
    AyahChange.sixHours => _('كل 6 ساعات', 'Every 6 hours'),
  };
  String get ayahChangeHint => _(
    'الميعاد تقريبي، لأن الموبايل ممكن يأخّره عشان البطارية.',
    'The time is approximate: the phone may put it off to save the battery.',
  );

  String get lockAyah => _('آية على شاشة القفل', 'Ayah on the lock screen');
  String get lockAyahHint => _(
    'على الخلفية، أو في إشعار صامت',
    'On the wallpaper, or in a silent notification',
  );
  String lockMethodName(LockMethod method) => switch (method) {
    LockMethod.wallpaper => _('خلفية', 'Wallpaper'),
    LockMethod.notification => _('إشعار صامت', 'Silent notification'),
  };
  String get noticeHint => _(
    'خلفيتك بتفضل زي ما هي. الآية الطويلة بيظهر أولها، وتبان كاملة لما تفتح الإشعار. ولو مسحته، يرجع مع الآية الجاية.\n\nظهوره على شاشة القفل بيرجع لإعدادات موبايلك. لو عايز الآية ظاهرة على طول، اختار الخلفية.\n\nعلى سامسونج: من إعدادات إشعارات شاشة القفل اختار "البطاقات" (Cards) و"إظهار المحتوى" (Show content). خد بالك إن إظهار المحتوى بيبيّن إشعارات كل التطبيقات، زي الرسايل.\n\nعلى HONOR: الإشعار بيظهر لو وصل والموبايل مقفول، وبيختفي من شاشة القفل بعد ما تفتحه.',
    'Your wallpaper stays as it is. A long ayah shows its beginning, and all of it when you open the notification. If you dismiss it, it comes back with the next ayah.\n\nWhether it shows on the lock screen is up to your phone\'s settings. To see the ayah all the time, choose the wallpaper.\n\nOn Samsung: in the lock screen notification settings choose Cards and Show content. Mind that Show content reveals the notifications of all apps, such as messages.\n\nOn HONOR: it shows if it came while the phone was locked, until you unlock it.',
  );
  String get noticeSettings => _('إعدادات الإشعارات', 'Notification settings');
  String get lockBackground => _('الخلفية', 'Background');
  String lockBackgroundName(LockBackground background) => switch (background) {
    LockBackground.photo => _('صورتك', 'Your photo'),
    LockBackground.green => _('أخضر', 'Green'),
    LockBackground.cream => _('كريمي', 'Cream'),
    LockBackground.night => _('ليلي', 'Night'),
  };
  String get currentPhoto => _('صورة القفل الحالية', 'My lock picture now');
  String get galleryPhoto => _('اختار من الاستوديو', 'Pick from the gallery');
  String get currentPhotoWhy => _(
    'عشان نجيب الصورة اللي على شاشة القفل دلوقتي ونحط عليها الآية، أندرويد بيطلب إذن الصور (اختار السماح بالكل)، وممكن يطلب كمان "الوصول إلى كل الملفات".\n\nالتطبيق بيستخدمهم للصورة دي بس، وهي بتفضل على موبايلك. وبعد ما نجيبها تقدر تلغي الإذن من إعدادات الموبايل.',
    'To take the picture that is on your lock screen and put the ayah on it, Android asks for the photos permission (choose Allow all), and may ask for "All files access" too.\n\nThe app uses them for this picture only, and it stays on your phone. Once it is taken, you can withdraw them in your phone\'s settings.',
  );

  /// Null when there is nothing to say.
  String? currentPhotoTaken(PhotoPick pick) => switch (pick) {
    PhotoPick.picked || PhotoPick.cancelled => null,
    PhotoPick.notAllowed => _(
      'من غير الإذن مش هنقدر نجيبها. تقدر تختار صورة من الاستوديو.',
      "It can't be taken without the permission. You can pick one from the gallery.",
    ),
    PhotoPick.ours => _(
      'الصورة اللي على شاشة القفل عليها آية من التطبيق. اختار صورة من الاستوديو.',
      'The picture on your lock screen has our ayah on it. Pick one from the gallery.',
    ),
    PhotoPick.failed => _(
      'مقدرناش نفتح الصورة اللي على شاشة القفل. اختارها من الاستوديو.',
      "The picture on your lock screen can't be opened. Pick it from the gallery.",
    ),
  };
  String get removePhoto => _('إزالة صورتي', 'Remove my photo');
  String get photoFailed =>
      _('مقدرناش نفتح الصورة دي. جرّب غيرها.', "That photo can't be opened.");
  String get ayahPlace => _('مكان الآية', "The ayah's place");
  String get dragHint => _(
    'اسحب الإطار لتحريكه، والأركان لتغيير مساحته',
    'Drag the frame to move it, and its corners to resize it',
  );
  String quickPlace(int at) =>
      [_('فوق', 'Top'), _('الوسط', 'Middle'), _('تحت', 'Bottom')][at];
  String get anotherAyah => _('آية تانية', 'Another ayah');
  String get lockTextSize => _('حجم النص', 'Text size');
  String lockTextSizeName(LockTextSize size) => switch (size) {
    LockTextSize.small => _('صغير', 'Small'),
    LockTextSize.medium => _('متوسط', 'Medium'),
    LockTextSize.large => _('كبير', 'Large'),
    LockTextSize.largest => _('كبير جدًا', 'Largest'),
  };
  String get lockApply =>
      _('حطّها على شاشة القفل', 'Put it on the lock screen');
  String get agree => _('موافق', 'OK');
  String get lockWarningTitle =>
      _('خلفية شاشة القفل هتتغيّر', 'Your lock wallpaper will change');
  String lockWarning({required bool canTakeCurrent}) => canTakeCurrent
      ? _(
          'الصورة اللي على شاشة القفل دلوقتي هتتغيّر، ومش هنقدر نرجّعها لوحدنا. لو عايز تفضل بيها، اختار "صورة القفل الحالية" الأول.',
          "The picture on your lock screen now will be replaced, and we can't bring it back. To keep it, choose 'My lock picture now' first.",
        )
      : _(
          'الصورة اللي على شاشة القفل دلوقتي هتتغيّر، ومش هنقدر نرجّعها لوحدنا. لو عايز تفضل بيها، اختارها من الاستوديو.',
          "The picture on your lock screen now will be replaced, and we can't bring it back. To keep it, pick it from your gallery.",
        );
  String lockApplied(LockResult result, LockMethod method) => switch (result) {
    LockResult.done => _(
      'الآية بقت على شاشة القفل',
      'It is on the lock screen',
    ),
    LockResult.notAllowed when method == LockMethod.notification => _(
      'الإشعارات مقفولة. افتحها من إعدادات الموبايل وجرّب تاني.',
      "Notifications are off. Allow them in the phone's settings and try again.",
    ),
    LockResult.notAllowed => _(
      'الموبايل مش بيسمح بتغيير خلفية شاشة القفل',
      "This phone doesn't allow changing the lock wallpaper",
    ),
    LockResult.notOurs || LockResult.failed => _(
      'مقدرناش نغيّر الخلفية. جرّب تاني.',
      "The wallpaper couldn't be changed. Try again.",
    ),
  };
  String lockStopped(LockStop stop) => switch (stop) {
    LockStop.photoBack => _(
      'رجّعنا صورتك من غير الآية',
      'Your photo is back, without the ayah',
    ),
    LockStop.removed => _(
      'شلنا خلفيتنا، ورجعت خلفية الشاشة الرئيسية',
      'Our wallpaper is gone, and the home one is back',
    ),
    LockStop.hidden => _('الإشعار اتشال', 'The notification is gone'),
    LockStop.notOurs => _(
      'الآية وقفت، ومغيّرناش الخلفية اللي على شاشة القفل',
      'It is off, and the wallpaper there was left as it is',
    ),
  };
  String lockWentOff(LockMethod method) => switch (method) {
    LockMethod.wallpaper => _(
      'وقفت لأن خلفية القفل اتغيّرت من بره التطبيق، ومش بنكتب فوق صورتك.',
      'It went off because the lock wallpaper was changed outside the app. Your picture was left alone.',
    ),
    LockMethod.notification => _(
      'وقفت لأن الإشعارات اتقفلت من إعدادات الموبايل.',
      "It went off because notifications were turned off in the phone's settings.",
    ),
  };
  String get lockFixedOnly => _(
    'الموبايل ده مش بيقول لنا لو غيّرت الخلفية، فالآية بتفضل ثابتة عشان ما نكتبش فوق صورتك.',
    "This phone doesn't tell us when you change the wallpaper, so the ayah stays the same and your picture is safe.",
  );

  // Bookmarks.
  String get recentPages => _('آخر الصفحات', 'Recent pages');
  String get pageBookmarks => _('صفحات محفوظة', 'Saved pages');
  String get ayahBookmarks => _('آيات محفوظة', 'Saved ayahs');
  String get noTag => _('من غير تصنيف', 'No tag');
  String get noBookmarks => _('لسه مفيش مرجعيات', 'No bookmarks yet');
  String get noBookmarksHint => _(
    'اضغط ضغطة مطوّلة على آية، أو احفظ الصفحة من فوق',
    'Press an ayah for long, or save the page from the top bar',
  );
  String get sort => _('ترتيب', 'Sort');
  String get sortDate => _('الأحدث أولًا', 'Newest first');
  String get sortPlace => _('ترتيب المصحف', "In the Mushaf's order");
  String get sortTag => _('حسب التصنيف', 'By tag');
  String get tags => _('التصنيفات', 'Tags');
  String get newTag => _('تصنيف جديد', 'New tag');
  String get tagName => _('اسم التصنيف', "The tag's name");
  String get rename => _('إعادة تسمية', 'Rename');
  String get deleteTagHint => _(
    'المرجعيات اللي عليها التصنيف ده هتفضل موجودة',
    'The bookmarks that have it stay',
  );
  String get bookmarkRemoved => _('اتحذفت المرجعية', 'Bookmark removed');

  // An ayah.
  String get bookmark => _('حفظ', 'Save');
  String get tag => _('تصنيف', 'Tag');
  String get share => _('مشاركة', 'Share');
  String get copy => _('نسخ', 'Copy');
  String get play => _('تشغيل', 'Play');
  String get copied => _('اتنسخت الآية', 'Ayah copied');
  String get savePage => _('حفظ الصفحة', 'Save the page');
  String get unsavePage => _('إلغاء حفظ الصفحة', 'Remove the saved page');

  // The Mushaf's look.
  String get display => _('عرض المصحف', 'Display');
  String get fontSize => _('حجم الخط', 'Font size');
  String get pageMode => _('إضاءة الصفحة', "The page's light");
  String get light => _('فاتح', 'Light');
  String get dark => _('داكن', 'Dark');
  String get mushafSettings => _('إعدادات المصحف', 'Mushaf settings');
  String get allMushafSettings =>
      _('الرواية والألوان وباقي الإعدادات', 'Riwaya, colours and more');
  String get enlarge => _('تكبير المعاينة', 'Enlarge the preview');
  String get riwaya => _('الرواية', 'Riwaya');
  String get colors => _('الألوان', 'Colours');
  String get font => _('الخط', 'Text');
  String get frames => _('البراويز', 'Frames');
  String get apply => _('تطبيق', 'Apply');
  String get applied => _('اتطبّقت الإعدادات', 'Settings applied');
  String get reset => _('الشكل الأصلي', 'Original look');
  String get unsavedTitle => _('تطبّق التغييرات؟', 'Apply the changes?');
  String get unsavedHint => _(
    'غيّرت شكل المصحف ولسه ما طبّقتوش',
    'You changed how the Mushaf looks and have not applied it',
  );
  String get discard => _('تجاهل', 'Discard');
  String get presets => _('أطقم جاهزة', 'Ready-made');
  String get customColor => _('لون مخصص', 'Your own colour');
  String get hue => _('اللون', 'Hue');
  String get saturation => _('التشبّع', 'Saturation');
  String get brightness => _('الإضاءة', 'Brightness');
  String get bold => _('خط سميك', 'Bold text');
  String get showHeader =>
      _('اسم الجزء والسورة فوق الصفحة', 'Juz and surah above the page');
  String get quarterMessage =>
      _('تنبيه الأحزاب والأرباع', 'Name the hizb and its quarters');
  String get showBookmarks =>
      _('تظليل الآيات المحفوظة', 'Highlight saved ayahs');
  String get suraFrame => _('برواز السورة', "The surah's frame");
  String get pageBorder => _('برواز الصفحة', "The page's border");
  String get riwayaSoon => _(
    'باقي الروايات هتظهر مع التحديث الجاي للمصحف',
    'The other riwayat come with the next update of the Mushaf',
  );
  String get framesSoon => _(
    'البراويز هتشتغل مع التحديث الجاي للمصحف',
    'The frames come with the next update of the Mushaf',
  );
  String get tajweedColors => _(
    'ألوان التجويد ثابتة، ولون الخط بيغيّر باقي الحروف',
    "The tajweed colours stay; the text's colour changes the other letters",
  );

  // Mistakes.
  String get mistakes => _('الأخطاء', 'Mistakes');
  String get mistakeShort => _('خطأ', 'Mistake');
  String get addMistake => _('تسجيل خطأ', 'Mark a mistake');
  String get mistakeTitle => _('الخطأ في الكلمة', "The word's mistake");
  String get whichRule => _('الخطأ في أنهي حكم؟', 'Which rule was missed?');
  String get unsureKind => _('مش متأكد من القسم', 'Not sure which');
  String get mistakeAdded => _('اتسجّل الخطأ', 'Mistake marked');
  String get toCorrect => _('محتاجة تصحيح', 'To correct');
  String get corrected => _('اتصحّحت', 'Corrected');
  String get markCorrected => _('صحّحت الخطأ', 'I corrected it');
  String get markWrong => _('لسه محتاج تصحيح', 'Not corrected yet');
  String get reciteAgain => _('سمّعها تاني', 'Recite it again');
  String get reciteAgainHint => _(
    'الخطأ ده بيتصحّح لما تسمّع الآية صح',
    'It is corrected when you recite the ayah right',
  );
  String get hearAyah => _('اسمع الآية', 'Hear the ayah');
  String get openInMushaf => _('افتحها في المصحف', 'Open in the Mushaf');
  String get noMistakes => _('مفيش أخطاء مسجّلة', 'No mistakes marked');
  String get noMistakesHint => _(
    'وانت بتقرأ، اضغط ضغطة مطوّلة على الكلمة واختار "خطأ"',
    'While reading, press a word for long and choose "Mistake"',
  );
  String get allCorrected =>
      _('ما شاء الله، كل الأخطاء اتصحّحت', 'All mistakes are corrected');
  String get noneCorrected =>
      _('لسه مفيش أخطاء اتصحّحت', 'None are corrected yet');
  String mistake(Mistake m) => [
    name(m.rule.nameAr, m.rule.nameEn),
    if (m.kind case final kind?) name(kind.nameAr, kind.nameEn),
  ].join(isArabic ? '، ' : ', ');

  // Sound.
  String get audioLibrary => _('المكتبة الصوتية', 'Audio library');
  String get all => _('الكل', 'All');
  String get murattal => _('مرتّل', 'Murattal');
  String get mujawwad => _('مجوّد', 'Mujawwad');
  String get muallim => _('معلّم', 'Teaching');
  String get reciterSearch => _('ابحث عن قارئ', 'Find a reciter');
  String get speed => _('السرعة', 'Speed');
  String get pause => _('إيقاف مؤقت', 'Pause');
  String get stop => _('إيقاف', 'Stop');
  String get nextAyah => _('الآية التالية', 'Next ayah');
  String get previousAyah => _('الآية السابقة', 'Previous ayah');
  String get player => _('المشغّل', 'Player');
  String get repeat => _('إعدادات التكرار', 'Repeat');
  String get range => _('نطاق محدد', 'A range');
  String get from => _('من', 'From');
  String get to => _('إلى', 'To');
  String get rangeStart => _('بداية النطاق', "The range's start");
  String get rangeEnd => _('نهاية النطاق', "The range's end");
  String get rangeInvalid => _(
    'نهاية النطاق لازم تكون بعد بدايته',
    'The range has to end after it starts',
  );
  String get repetition => _('التكرار', 'Repetition');
  String get repeatRange => _('تكرار النطاق', 'Repeat the range');
  String get repeatRangeHint =>
      _('من غير نطاق محدد بتتكرر السورة', 'Without a range, the surah repeats');
  String get repeatAyah => _('تكرار كل آية', 'Repeat each ayah');
  String get repeatAyahHint =>
      _('كل آية تتكرر قبل اللي بعدها', 'Each ayah, before the next');
  String get goOn => _('متابعة السور التالية', 'Go on to the next surahs');
  String get fewer => _('أقل', 'Fewer');
  String get more => _('أكتر', 'More');
  String get offline => _(
    'مفيش اتصال. شغّل الإنترنت، أو نزّل السورة قبلها',
    'No connection. Connect, or download the surah first',
  );
  String unavailable(String place) =>
      _('ملف $place مش متاح عند القارئ ده', 'This reciter has no $place');
  String get noAudioForRiwaya => _(
    'التلاوات متاحة دلوقتي لمصاحف حفص بس',
    'For now the recitations are for the Hafs Mushafs only',
  );
  String get downloads => _('تحميل السور', 'Download surahs');
  String get download => _('تحميل', 'Download');
  String get downloaded => _('محمّلة', 'Downloaded');
  String get downloadFailed =>
      _('التحميل ما كملش', 'The download did not finish');
  String deleteDownload(String surah) =>
      _('حذف سورة $surah من الموبايل؟', 'Delete $surah from the phone?');

  // The app's settings.
  String get settings => _('الإعدادات', 'Settings');
  String get appearance => _('مظهر التطبيق', "The app's look");
  String get asPhone => _('حسب الموبايل', 'As the phone');
  String get language => _('اللغة', 'Language');
  String get reading => _('القراءة', 'Reading');
  String get volumeKeys =>
      _('تقليب الصفحات بأزرار الصوت', 'Turn pages with the volume keys');
  String get keepAwake =>
      _('الشاشة ما تطفيش وانت بتقرأ', 'Keep the screen on while reading');
  String get backup => _('نسخة احتياطية', 'Backup');
  String get export =>
      _('تصدير المرجعيات والأخطاء', 'Export the bookmarks and mistakes');
  String get import => _('استيراد نسخة', 'Import a backup');
  String imported(int n) => _('العناصر الجديدة: $n', 'New items: $n');
  String get importFailed => _(
    'الملف ده مش نسخة احتياطية من التطبيق',
    'This file is not a backup of the app',
  );
  String get about => _('عن التطبيق', 'About');
  String get aboutText => _(
    'صفحات المصحف من طبعة مجمع الملك فهد.',
    'The pages follow the King Fahd Complex print.',
  );
  String get shareApp => _('شارك التطبيق', 'Share the app');
  String get shareAppHint =>
      _('الدال على الخير كفاعله', 'Send it to family and friends');
  String get shareAppText => _(
    'مصحف إقراء: القرآن كاملًا بتلاوات كبار القراء، وتكرار للحفظ، وتسجيل أخطاء التجويد وتصحيحها.',
    'Mushaf Iqraa: the whole Quran with recitations, repetition for memorising, and marking tajweed mistakes to correct.',
  );
  String get forAndroid => _('أندرويد', 'Android');
  String get forIphone => _('آيفون', 'iPhone');
  String get linkFailed => _('اللينك ما فتحش', 'The link did not open');

  // The company, as quraniqraa.com says.
  String get aboutIqraa => _('عن إقراء', 'About Iqraa');
  String get companyName =>
      _('شركة إقراء لتقنية المعلومات', 'Iqraa Information Technology Company');
  String get companyLine => _(
    'متخصصة في ابتكار وتنفيذ التطبيقات القرآنية',
    'Creating and building Quran apps',
  );
  String get teachers => _('معلم ومعلمة', 'teachers');
  String get countries => _('دولة', 'countries');
  String get sessions => _('جلسة', 'sessions');
  String get whoWeAre => _('من نحن', 'Who we are');
  String get companyAbout => _(
    'شركة سعودية ذات مسؤولية محدودة مقرها الرياض، ولها أفرع ووكلاء في عدد من الدول العربية.',
    'A Saudi limited liability company based in Riyadh, with branches and agents in several Arab countries.',
  );
  String get companyVision => _(
    'تعمل على إقامة شراكات حول العالم لتغطية أكبر عدد من اللغات، وإتاحة معلمين ومعلمات من جنسيات مختلفة يناسبون لغة الطالب وتوقيته.',
    'It builds partnerships around the world to cover more languages, with teachers of many nationalities who suit each student’s language and time zone.',
  );
  String get whatWeOffer => _('ماذا نقدّم', 'What we offer');
  String get offerLive =>
      _('جلسات قرآن مباشرة بالصوت والصورة', 'Live Quran sessions with video');
  String get offerTeachers =>
      _('معلمون ومعلمات مجازون', 'Certified teachers, men and women');
  String get offerReadings => _('القراءات العشر', 'The ten readings');
  String get offerEveryone =>
      _('للرجال والنساء والأطفال', 'For men, women and children');
  String get offerTime => _('على مدار الساعة', 'Around the clock');
  String get ourApps => _('تطبيقاتنا', 'Our apps');
  String get companyDetails => _('بيانات الشركة', 'Company details');
  String get headOffice => _('المقر الرئيسي', 'Head office');
  String get riyadh => _('الرياض، السعودية', 'Riyadh, Saudi Arabia');
  String get commercialRegister => _('السجل التجاري', 'Commercial register');
  String get chamber => _('عضوية الغرفة التجارية', 'Chamber of commerce');
  String get site => _('الموقع', 'Website');

  String get privacy => _('سياسة الخصوصية', 'Privacy policy');
  String get version => _('الإصدار', 'Version');
  String get licenses => _('التراخيص', 'Licences');

  String part(MushafPart part) => switch (part) {
    MushafPart.background => _('خلفية الصفحة', 'Page'),
    MushafPart.text => _('الخط', 'Text'),
    MushafPart.suraHeader => _('إطار السورة', 'Surah frame'),
    MushafPart.suraName => _('اسم السورة', 'Surah name'),
    MushafPart.ayahNumber => _('رقم الآية', 'Ayah number'),
    MushafPart.pageHeader => _('الجزء والسورة', 'Page header'),
    MushafPart.selection => _('الآية المحددة', 'Selected ayah'),
    MushafPart.bookmark => _('الآية المحفوظة', 'Saved ayah'),
    MushafPart.pageBorder => _('برواز الصفحة', 'Page border'),
  };

  String kindOf(Reciter reciter) => [
    _(
      reciter.warsh ? 'ورش عن نافع' : 'حفص عن عاصم',
      reciter.warsh ? "Warsh 'an Nafi" : "Hafs 'an Asim",
    ),
    switch (reciter.type) {
      ReadingType.murattal => murattal,
      ReadingType.mujawwad => mujawwad,
      ReadingType.muallim => muallim,
    },
  ].join(' · ');

  String get warsh => _('ورش', 'Warsh');
  String get listen => _('استماع', 'Listen');
  String get moreOptions => _('المزيد', 'More');
  String get pageNumber => _('رقم الصفحة', 'Page number');
  String get smaller => _('تصغير الخط', 'Smaller text');
  String get larger => _('تكبير الخط', 'Larger text');
  String get edit => _('تعديل', 'Edit');
  String get quarter => _('ربع', '¼');
  String get half => _('نصف', '½');
  String get threeQuarters => _('ثلاثة أرباع', '¾');
}
