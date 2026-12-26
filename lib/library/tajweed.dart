/// A mistake's kind inside its [TajweedRule].
class TajweedKind {
  const TajweedKind(this.id, this.nameAr, this.nameEn);

  final String id;
  final String nameAr;
  final String nameEn;
}

/// A rule of tajweed that a reader can miss. The ids are saved, so they stay.
class TajweedRule {
  const TajweedRule(this.id, this.nameAr, this.nameEn, [this.kinds = const []]);

  final String id;
  final String nameAr;
  final String nameEn;

  /// Empty when the rule has no parts.
  final List<TajweedKind> kinds;

  TajweedKind? kind(String? id) => kinds.where((k) => k.id == id).firstOrNull;

  static TajweedRule? find(Object? id) =>
      tajweedRules.where((r) => r.id == id).firstOrNull;
}

const tajweedRules = [
  TajweedRule('noon', 'النون الساكنة والتنوين', 'Noon sakinah and tanween', [
    TajweedKind('izhar', 'الإظهار الحلقي', 'Izhar halqi'),
    TajweedKind('idgham_ghunnah', 'الإدغام بغنة', 'Idgham with ghunnah'),
    TajweedKind('idgham', 'الإدغام بغير غنة', 'Idgham without ghunnah'),
    TajweedKind('iqlab', 'الإقلاب', 'Iqlab'),
    TajweedKind('ikhfa', 'الإخفاء الحقيقي', 'Ikhfa haqiqi'),
  ]),
  TajweedRule('meem', 'الميم الساكنة', 'Meem sakinah', [
    TajweedKind('ikhfa', 'الإخفاء الشفوي', 'Ikhfa shafawi'),
    TajweedKind('idgham', 'إدغام المثلين الصغير', 'Idgham mithlayn'),
    TajweedKind('izhar', 'الإظهار الشفوي', 'Izhar shafawi'),
  ]),
  TajweedRule(
    'ghunnah',
    'غنة النون والميم المشددتين',
    'Ghunnah of noon and meem mushaddad',
  ),
  TajweedRule('madd', 'المدود', 'Madd', [
    TajweedKind('tabii', 'المد الطبيعي', 'Madd tabii'),
    TajweedKind('muttasil', 'المد المتصل', 'Madd muttasil'),
    TajweedKind('munfasil', 'المد المنفصل', 'Madd munfasil'),
    TajweedKind('lazim', 'المد اللازم', 'Madd lazim'),
    TajweedKind('arid', 'المد العارض للسكون', 'Madd arid lis-sukoon'),
    TajweedKind('leen', 'مد اللين', 'Madd leen'),
    TajweedKind('badal', 'مد البدل', 'Madd badal'),
    TajweedKind('iwad', 'مد العوض', 'Madd iwad'),
    TajweedKind('silah_sughra', 'مد الصلة الصغرى', 'Madd silah sughra'),
    TajweedKind('silah_kubra', 'مد الصلة الكبرى', 'Madd silah kubra'),
  ]),
  TajweedRule('qalqalah', 'القلقلة', 'Qalqalah', [
    TajweedKind('sughra', 'قلقلة صغرى', 'Qalqalah sughra'),
    TajweedKind('kubra', 'قلقلة كبرى', 'Qalqalah kubra'),
  ]),
  TajweedRule('tafkheem', 'التفخيم والترقيق', 'Tafkheem and tarqeeq', [
    TajweedKind('istila', 'تفخيم حروف الاستعلاء', 'Heavy istila letters'),
    TajweedKind('istifal', 'ترقيق حروف الاستفال', 'Light istifal letters'),
    TajweedKind('ra_heavy', 'تفخيم الراء', 'Heavy ra'),
    TajweedKind('ra_light', 'ترقيق الراء', 'Light ra'),
    TajweedKind('allah_heavy', 'تفخيم لام لفظ الجلالة', "Heavy lam of 'Allah'"),
    TajweedKind('allah_light', 'ترقيق لام لفظ الجلالة', "Light lam of 'Allah'"),
  ]),
  TajweedRule('lam', 'اللام الساكنة', 'Lam sakinah', [
    TajweedKind('qamari', 'الإظهار القمري', 'Izhar qamari'),
    TajweedKind('shamsi', 'الإدغام الشمسي', 'Idgham shamsi'),
    TajweedKind('verb', 'لام الفعل والحرف', 'Lam of verbs and particles'),
  ]),
  TajweedRule(
    'idgham',
    'إدغام المتماثلين والمتجانسين والمتقاربين',
    'Idgham of like and near letters',
    [
      TajweedKind('mithlayn', 'إدغام المتماثلين', 'Mutamathilayn'),
      TajweedKind('mutajanisayn', 'إدغام المتجانسين', 'Mutajanisayn'),
      TajweedKind('mutaqaribayn', 'إدغام المتقاربين', 'Mutaqaribayn'),
    ],
  ),
  TajweedRule('makhraj', 'مخارج الحروف', "The letters' articulation", [
    TajweedKind('jawf', 'الجوف', 'Al-jawf'),
    TajweedKind('halq', 'الحلق', 'The throat'),
    TajweedKind('lisan', 'اللسان', 'The tongue'),
    TajweedKind('shafatan', 'الشفتان', 'The lips'),
    TajweedKind('khayshum', 'الخيشوم', 'Al-khayshum'),
  ]),
  TajweedRule('sifat', 'صفات الحروف', "The letters' qualities", [
    TajweedKind('hams', 'الهمس والجهر', 'Hams and jahr'),
    TajweedKind('shiddah', 'الشدة والرخاوة', 'Shiddah and rakhawah'),
    TajweedKind('itbaq', 'الإطباق والانفتاح', 'Itbaq and infitah'),
    TajweedKind('safeer', 'الصفير', 'Safeer'),
    TajweedKind('tafashshi', 'التفشي', 'Tafashshi'),
    TajweedKind('istitalah', 'الاستطالة', 'Istitalah'),
    TajweedKind('takreer', 'تكرير الراء', 'Takreer of ra'),
  ]),
  TajweedRule('hamzah', 'الهمزات', 'Hamzah', [
    TajweedKind('wasl', 'همزة الوصل', 'Hamzat al-wasl'),
    TajweedKind('qat', 'همزة القطع', 'Hamzat al-qat'),
  ]),
  TajweedRule('waqf', 'الوقف والابتداء', 'Stopping and starting', [
    TajweedKind('waqf', 'وقف في غير موضعه', 'Stopping in the wrong place'),
    TajweedKind('ibtida', 'ابتداء غير صحيح', 'Starting in the wrong place'),
    TajweedKind('sakt', 'ترك السكت', 'Leaving out the sakt'),
    TajweedKind(
      'ending',
      'نطق آخر الكلمة عند الوقف',
      "The word's end at a stop",
    ),
  ]),
  TajweedRule('lahn', 'اللحن الجلي', 'Clear mistake (lahn jali)', [
    TajweedKind('vowel', 'تغيير حركة', 'A changed vowel'),
    TajweedKind('letter', 'تغيير حرف', 'A changed letter'),
    TajweedKind('missing', 'نقص حرف أو كلمة', 'A letter or word left out'),
    TajweedKind('added', 'زيادة حرف أو كلمة', 'A letter or word added'),
  ]),
];
