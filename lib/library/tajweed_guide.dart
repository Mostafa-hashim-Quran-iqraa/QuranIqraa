import '../mushaf/mushaf_index.dart';
import 'asset_json.dart';

/// An ayah in which a rule is heard, at [words].
class TajweedExample {
  TajweedExample.fromJson(Map<String, dynamic> json)
    : ayah = AyahRef.parse(json['ayah'])!,
      surahAr = json['surahAr'] as String,
      surahEn = json['surahEn'] as String,
      before = json['before'] as String,
      words = json['words'] as String,
      after = json['after'] as String,
      noteAr = json['ar'] as String,
      noteEn = json['en'] as String;

  final AyahRef ayah;
  final String surahAr;
  final String surahEn;

  /// The rest of the ayah around [words]. Empty when there is none.
  final String before;
  final String words;
  final String after;
  final String noteAr;
  final String noteEn;
}

class TajweedLesson {
  TajweedLesson.fromJson(Map<String, dynamic> json)
    : titleAr = json['ar'] as String,
      titleEn = json['en'] as String,
      letters = json['letters'] as String,
      textAr = [for (final text in json['textAr'] as List) text as String],
      textEn = [for (final text in json['textEn'] as List) text as String],
      examples = [
        for (final example in json['examples'] as List)
          TajweedExample.fromJson(example as Map<String, dynamic>),
      ];

  final String titleAr;
  final String titleEn;

  /// The letters of the rule, or when it is there. In Arabic.
  final String letters;

  /// A paragraph each.
  final List<String> textAr;
  final List<String> textEn;
  final List<TajweedExample> examples;
}

class TajweedChapter {
  TajweedChapter.fromJson(Map<String, dynamic> json)
    : titleAr = json['ar'] as String,
      titleEn = json['en'] as String,
      lessons = [
        for (final rule in json['rules'] as List)
          TajweedLesson.fromJson(rule as Map<String, dynamic>),
      ];

  final String titleAr;
  final String titleEn;
  final List<TajweedLesson> lessons;
}

/// Made by `tool/tajweed/make.py`.
Future<List<TajweedChapter>> loadTajweed() async => [
  for (final chapter in await loadJson('assets/tajweed/rules.json') as List)
    TajweedChapter.fromJson(chapter as Map<String, dynamic>),
];
