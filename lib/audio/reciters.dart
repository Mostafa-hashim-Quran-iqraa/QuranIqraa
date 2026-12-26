enum ReadingType { murattal, mujawwad, muallim }

/// One reciter in one kind of reading. The [id] is the folder on
/// everyayah.com, and of the downloads on the phone, so it stays when [audio]
/// changes. A folder is here only after a sample of its files was found,
/// from the first surah to the last (2026-12-26).
class Reciter {
  const Reciter(
    this.id,
    this.nameAr,
    this.nameEn, {
    this.type = ReadingType.murattal,
    this.warsh = false,
    this.audio,
    this.image,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final ReadingType type;

  /// Warsh 'an Nafi; the others are Hafs.
  final bool warsh;

  /// The folder of the ayahs' files, 001001.mp3 and so on, on our own server.
  /// Without it they come from everyayah.com.
  final String? audio;

  /// The link of the reciter's picture. Without it the first letters show.
  final String? image;

  /// The link of one of the files.
  Uri file(String name) {
    final folder = audio ?? 'https://everyayah.com/data/$id';
    return Uri.parse('${folder.replaceFirst(RegExp(r'/+$'), '')}/$name');
  }

  /// The first letter of the first and of the family name.
  String initials(String name) {
    final words = name.replaceAll('الـ', '').split(' ');
    String letter(String word) {
      final bare = word.startsWith('ال') && word.length > 3
          ? word.substring(2)
          : word;
      return bare.substring(0, 1);
    }

    return words.length == 1
        ? letter(words.first)
        // Not joined: in Arabic they would become one shape.
        : '${letter(words.first)}\u200C ${letter(words.last)}';
  }

  @override
  bool operator ==(Object other) => other is Reciter && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

const reciters = [
  Reciter('Husary_128kbps', 'محمود خليل الحصري', 'Mahmoud Khalil Al-Husary'),
  Reciter(
    'Minshawy_Murattal_128kbps',
    'محمد صديق المنشاوي',
    'Mohamed Siddiq Al-Minshawi',
  ),
  Reciter(
    'Abdul_Basit_Murattal_192kbps',
    'عبد الباسط عبد الصمد',
    'Abdul Basit Abdus Samad',
  ),
  Reciter('Alafasy_128kbps', 'مشاري راشد العفاسي', 'Mishary Rashid Alafasy'),
  Reciter('MaherAlMuaiqly128kbps', 'ماهر المعيقلي', 'Maher Al-Muaiqly'),
  Reciter(
    'Abdurrahmaan_As-Sudais_192kbps',
    'عبد الرحمن السديس',
    'Abdurrahman As-Sudais',
  ),
  Reciter('Saood_ash-Shuraym_128kbps', 'سعود الشريم', 'Saud Ash-Shuraim'),
  Reciter('Yasser_Ad-Dussary_128kbps', 'ياسر الدوسري', 'Yasser Ad-Dussary'),
  Reciter('Nasser_Alqatami_128kbps', 'ناصر القطامي', 'Nasser Al-Qatami'),
  Reciter('Ghamadi_40kbps', 'سعد الغامدي', 'Saad Al-Ghamdi'),
  Reciter(
    'ahmed_ibn_ali_al_ajamy_128kbps',
    'أحمد بن علي العجمي',
    'Ahmed ibn Ali Al-Ajmi',
  ),
  Reciter(
    'Abu_Bakr_Ash-Shaatree_128kbps',
    'أبو بكر الشاطري',
    'Abu Bakr Ash-Shatri',
  ),
  Reciter('Hudhaify_128kbps', 'علي الحذيفي', 'Ali Al-Hudhaify'),
  Reciter('Muhammad_Ayyoub_128kbps', 'محمد أيوب', 'Muhammad Ayyub'),
  Reciter('Muhammad_Jibreel_128kbps', 'محمد جبريل', 'Muhammad Jibreel'),
  Reciter('Abdullah_Basfar_192kbps', 'عبد الله بصفر', 'Abdullah Basfar'),
  Reciter('Hani_Rifai_192kbps', 'هاني الرفاعي', 'Hani Ar-Rifai'),
  Reciter(
    'Abdullaah_3awwaad_Al-Juhaynee_128kbps',
    'عبد الله عواد الجهني',
    'Abdullah Awad Al-Juhani',
  ),
  Reciter('Salah_Al_Budair_128kbps', 'صلاح البدير', 'Salah Al-Budair'),
  Reciter(
    'Muhsin_Al_Qasim_192kbps',
    'عبد المحسن القاسم',
    'Abdul Muhsin Al-Qasim',
  ),
  Reciter('Abdullah_Matroud_128kbps', 'عبد الله مطرود', 'Abdullah Matroud'),
  Reciter(
    'Salaah_AbdulRahman_Bukhatir_128kbps',
    'صلاح بوخاطر',
    'Salah Bukhatir',
  ),
  Reciter('Fares_Abbad_64kbps', 'فارس عباد', 'Fares Abbad'),
  Reciter('Ali_Jaber_64kbps', 'علي جابر', 'Ali Jaber'),
  Reciter('khalefa_al_tunaiji_64kbps', 'خليفة الطنيجي', 'Khalifa Al-Tunaiji'),
  Reciter(
    'mahmoud_ali_al_banna_32kbps',
    'محمود علي البنا',
    'Mahmoud Ali Al-Banna',
  ),
  Reciter(
    'Mohammad_al_Tablaway_128kbps',
    'محمد الطبلاوي',
    'Mohammad Al-Tablawi',
  ),
  Reciter(
    'Khaalid_Abdullaah_al-Qahtaanee_192kbps',
    'خالد القحطاني',
    'Khalid Al-Qahtani',
  ),
  Reciter('Ahmed_Neana_128kbps', 'أحمد نعينع', 'Ahmed Neana'),
  Reciter(
    'Muhammad_AbdulKareem_128kbps',
    'محمد عبد الكريم',
    'Muhammad Abdul Kareem',
  ),
  Reciter(
    'Ali_Hajjaj_AlSuesy_128kbps',
    'علي حجاج السويسي',
    'Ali Hajjaj Al-Suwaisi',
  ),
  Reciter('Sahl_Yassin_128kbps', 'سهل ياسين', 'Sahl Yassin'),
  Reciter('Yaser_Salamah_128kbps', 'ياسر سلامة', 'Yasser Salamah'),
  Reciter('Akram_AlAlaqimy_128kbps', 'أكرم العلاقمي', 'Akram Al-Alaqimi'),
  Reciter(
    'Husary_128kbps_Mujawwad',
    'محمود خليل الحصري',
    'Mahmoud Khalil Al-Husary',
    type: ReadingType.mujawwad,
  ),
  Reciter(
    'Minshawy_Mujawwad_192kbps',
    'محمد صديق المنشاوي',
    'Mohamed Siddiq Al-Minshawi',
    type: ReadingType.mujawwad,
  ),
  Reciter(
    'Abdul_Basit_Mujawwad_128kbps',
    'عبد الباسط عبد الصمد',
    'Abdul Basit Abdus Samad',
    type: ReadingType.mujawwad,
  ),
  Reciter(
    'Husary_Muallim_128kbps',
    'محمود خليل الحصري',
    'Mahmoud Khalil Al-Husary',
    type: ReadingType.muallim,
  ),
  Reciter(
    'Ayman_Sowaid_64kbps',
    'أيمن سويد',
    'Ayman Suwaid',
    type: ReadingType.muallim,
  ),
  Reciter(
    'warsh/warsh_ibrahim_aldosary_128kbps',
    'إبراهيم الدوسري',
    'Ibrahim Al-Dosary',
    warsh: true,
  ),
  Reciter(
    'warsh/warsh_yassin_al_jazaery_64kbps',
    'ياسين الجزائري',
    'Yassin Al-Jazaery',
    warsh: true,
  ),
];
