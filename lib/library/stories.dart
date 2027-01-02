import '../app/store.dart';
import 'adhkar.dart';
import 'asset_json.dart';

/// A paragraph, or words of the Quran.
class StoryPart {
  StoryPart.fromJson(Map<String, dynamic> json)
    : ar = json['ar'] as String? ?? '',
      en = json['en'] as String? ?? '',
      quran = switch (json['quran']) {
        final Map<String, dynamic> passage => Passage.fromJson(passage),
        _ => null,
      };

  final String ar;
  final String en;
  final Passage? quran;
}

class Story {
  Story.fromJson(
    Map<String, dynamic> json, {
    required this.ofAr,
    required this.ofEn,
  }) : titleAr = json['ar'] as String,
       titleEn = json['en'] as String,
       parts = [
         for (final part in json['parts'] as List)
           StoryPart.fromJson(part as Map<String, dynamic>),
       ];

  /// Whose story it is.
  final String ofAr;
  final String ofEn;

  final String titleAr;
  final String titleEn;
  final List<StoryPart> parts;
}

class Prophet {
  Prophet.fromJson(Map<String, dynamic> json)
    : nameAr = json['ar'] as String,
      nameEn = json['en'] as String,
      stories = [
        for (final story in json['stories'] as List)
          Story.fromJson(
            story as Map<String, dynamic>,
            ofAr: json['ar'] as String,
            ofEn: json['en'] as String,
          ),
      ];

  final String nameAr;
  final String nameEn;
  final List<Story> stories;
}

/// Made by `tool/stories/make.py`, in the order the prophets came.
Future<List<Prophet>> loadStories() async => [
  for (final prophet in await loadJson('assets/stories/stories.json') as List)
    Prophet.fromJson(prophet as Map<String, dynamic>),
];

/// The story that the next download shows: each comes after the last.
class StoryTurn {
  const StoryTurn(this._store);

  static const _key = 'story_turn';
  final Store _store;

  int get now => switch (_store.read(_key)) {
    final int turn when turn >= 0 => turn,
    _ => 0,
  };

  void next() => _store.write(_key, now + 1);
}
