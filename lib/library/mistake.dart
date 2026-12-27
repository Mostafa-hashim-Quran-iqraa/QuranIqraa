import '../mushaf/mushaf_index.dart';
import 'tajweed.dart';

/// A tajweed mistake on a word.
class Mistake {
  const Mistake({
    required this.word,
    required this.page,
    required this.rule,
    required this.date,
    this.kind,
    this.corrected,
    this.automatic = false,
  });

  final WordRef word;
  final int page;
  final TajweedRule rule;
  final TajweedKind? kind;
  final DateTime date;

  /// Null until the reader reads it right.
  final DateTime? corrected;

  /// Heard in a voice review, not marked by the reader.
  final bool automatic;

  bool get isOpen => corrected == null;

  /// Only reading the word right to the voice review corrects it: the reader is
  /// not the judge of what was heard.
  bool get needsReciting => automatic && isOpen;

  /// The same mistake on the same word.
  bool isSame(Mistake other) =>
      other.word == word &&
      other.rule.id == rule.id &&
      other.kind?.id == kind?.id;

  Mistake withCorrected(DateTime? corrected) => Mistake(
    word: word,
    page: page,
    rule: rule,
    kind: kind,
    date: date,
    corrected: corrected,
    automatic: automatic,
  );

  Map<String, Object?> toJson() => {
    'ayah': '${word.ayah}',
    'word': word.number,
    'text': word.text,
    'page': page,
    'rule': rule.id,
    if (kind case final kind?) 'kind': kind.id,
    'date': date.millisecondsSinceEpoch,
    if (corrected case final corrected?)
      'corrected': corrected.millisecondsSinceEpoch,
    if (automatic) 'automatic': true,
  };

  static Mistake? read(Object? json) {
    if (json is! Map) return null;
    final ayah = AyahRef.parse(json['ayah']);
    final rule = TajweedRule.find(json['rule']);
    final corrected = json['corrected'];
    if (ayah == null || rule == null) return null;
    if (json
        case {
          'word': final int word,
          'text': final String text,
          'page': final int page,
          'date': final int date,
        }
        when word > 0 && page >= 1 && page <= mushafPages) {
      return Mistake(
        word: WordRef(ayah, word, text),
        page: page,
        rule: rule,
        kind: rule.kinds.where((k) => k.id == json['kind']).firstOrNull,
        date: DateTime.fromMillisecondsSinceEpoch(date),
        corrected: corrected is int
            ? DateTime.fromMillisecondsSinceEpoch(corrected)
            : null,
        automatic: json['automatic'] == true,
      );
    }
    return null;
  }
}
