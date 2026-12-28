/// The Mushafs the reader can choose from.
enum Riwaya {
  hafs('حفص عن عاصم', "Hafs 'an Asim"),
  hafsTajweed('حفص عن عاصم للتجويد', "Hafs 'an Asim, tajweed colours"),
  shubah('شعبة عن عاصم', "Shubah 'an Asim"),
  duri('الدوري عن أبي عمرو', "Al-Duri 'an Abi Amr"),
  susi('السوسي عن أبي عمرو', "Al-Susi 'an Abi Amr"),
  qalun('قالون عن نافع', "Qalun 'an Nafi"),
  warsh('ورش عن نافع', "Warsh 'an Nafi");

  const Riwaya(this.nameAr, this.nameEn);

  final String nameAr;
  final String nameEn;

  /// The two prints of Hafs share their bookmarks; the others do not number
  /// the ayahs alike.
  String get numbering => this == hafsTajweed ? hafs.name : name;

  /// An ayah has the same number in it as in Hafs.
  bool get countsAsHafs =>
      this == hafs || this == hafsTajweed || this == shubah;

  /// The recitations' files are numbered as in Hafs, those of Warsh too. A
  /// Mushaf numbered otherwise needs a table before it can play them.
  bool get playsRecitations => this == hafs || this == hafsTajweed;

  /// Whether a recitation in it is understood. The model knows Hafs only.
  bool get understandsVoice => this == hafs || this == hafsTajweed;
}

/// The frame around a surah's name. The names are those of the Android SDK.
enum SuraFrame {
  none('بدون', 'None'),
  classic('كلاسيكي', 'Classic'),
  madinahLarge('المدينة الكبير', 'Madinah, large'),
  madinahFine('المدينة الممتاز', 'Madinah, fine'),
  madinah1414('المدينة 1414', 'Madinah 1414'),
  hafs('حفص', 'Hafs'),
  warsh('ورش', 'Warsh'),
  qalun('قالون', 'Qalun'),
  duri('الدوري', 'Al-Duri'),
  susi('السوسي', 'Al-Susi'),
  shubah('شعبة', 'Shubah');

  const SuraFrame(this.nameAr, this.nameEn);

  final String nameAr;
  final String nameEn;
}

/// The border around a page.
enum PageBorder {
  none('بدون', 'None'),
  madinahLarge('المدينة الكبير', 'Madinah, large'),
  madinahFine('المدينة الممتاز', 'Madinah, fine'),
  madinah1414('المدينة 1414', 'Madinah 1414'),
  hafs('حفص', 'Hafs'),
  warsh('ورش', 'Warsh'),
  qalun('قالون', 'Qalun'),
  duri('الدوري', 'Al-Duri'),
  susi('السوسي', 'Al-Susi'),
  shubah('شعبة', 'Shubah');

  const PageBorder(this.nameAr, this.nameEn);

  final String nameAr;
  final String nameEn;
}
