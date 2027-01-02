import '../mushaf/mushaf_index.dart';

enum ReadingType { murattal, mujawwad, muallim }

/// The recitations on our server, and `recitations.json`, the list of them.
const recitationsUrl =
    'https://quran-iqraa-bucket.s3.us-east-2.amazonaws.com/app/quran-audio';

/// One reciter in one kind of reading.
class Reciter {
  const Reciter(
    this.id,
    this.nameAr,
    this.nameEn, {
    this.type = ReadingType.murattal,
    this.warsh = false,
    this.broken = const {},
    this.image,
  });

  /// The folder on the server, and of the downloads on the phone:
  /// reciter/riwayah/style.
  final String id;
  final String nameAr;
  final String nameEn;
  final ReadingType type;

  /// Warsh 'an Nafi; the others are Hafs. The files of both are numbered as
  /// Hafs counts the ayahs.
  final bool warsh;

  /// The ayahs whose files are damaged: they do not play.
  final Set<AyahRef> broken;

  /// The link of the reciter's picture. Without it the first letters show.
  final String? image;

  static final _name = RegExp(r'^[a-z0-9-]+$');
  static final _ayah = RegExp(r'^(\d{3})/(\d{3})$');

  /// One of the list's. Null for one this version of the app does not know
  /// how to show, such as a new riwayah.
  static Reciter? fromJson(Object? json) {
    if (json
        case {
          'reciter': final String reciter,
          'riwayah': final String riwayah,
          'style': final String style,
          'name_ar': final String nameAr,
          'name_en': final String nameEn,
        }
        when _name.hasMatch(reciter) &&
            nameAr.isNotEmpty &&
            nameEn.isNotEmpty) {
      final type = ReadingType.values.asNameMap()[style];
      final warsh = riwayah == 'warsh-an-nafi';
      if (type == null || !warsh && riwayah != 'hafs-an-asim') return null;
      return Reciter(
        '$reciter/$riwayah/$style',
        nameAr,
        nameEn,
        type: type,
        warsh: warsh,
        broken: {
          if (json['broken_ayahs'] case final List<Object?> ayahs)
            for (final ayah in ayahs)
              if (_ayah.firstMatch('$ayah') case final match?)
                AyahRef(int.parse(match[1]!), int.parse(match[2]!)),
        },
        image: switch (json['image']) {
          final String image when image.isNotEmpty => image,
          _ => null,
        },
      );
    }
    return null;
  }

  /// The link of an ayah's file.
  Uri file(AyahRef ayah) => Uri.parse(
    '$recitationsUrl/$id/${'${ayah.surah}'.padLeft(3, '0')}'
    '/${'${ayah.ayah}'.padLeft(3, '0')}.mp3',
  );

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

/// Recites the examples of tajweed, slowly and as a teacher.
const tajweedTeacher = Reciter(
  'husary/hafs-an-asim/muallim',
  'محمود خليل الحصري',
  'Mahmoud Khalil Al-Husary',
  type: ReadingType.muallim,
);

/// Who recites until the reader chooses, and before the list first comes.
const firstReciter = Reciter(
  'husary/hafs-an-asim/murattal',
  'محمود خليل الحصري',
  'Mahmoud Khalil Al-Husary',
);
