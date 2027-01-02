import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../app/store.dart';
import '../mushaf/mushaf_index.dart';

enum DayPart {
  morning,
  evening;

  /// `AdhkarTimes.kt` has the same hours.
  static DayPart at(int hour) => hour >= 3 && hour < 14 ? morning : evening;
}

/// Words of the Quran as in Hafs, whatever the reader's riwaya is.
class Passage {
  const Passage({
    required this.from,
    required this.to,
    required this.surahAr,
    required this.surahEn,
    required this.ayahs,
    this.basmala,
  });

  Passage.fromJson(Map<String, dynamic> json)
    : from = AyahRef.parse(json['from'])!,
      to = AyahRef.parse(json['to'])!,
      surahAr = json['ar'] as String,
      surahEn = json['en'] as String,
      ayahs = [for (final text in json['ayahs'] as List) text as String],
      basmala = json['basmala'] as String?;

  final AyahRef from;
  final AyahRef to;
  final String surahAr;
  final String surahEn;

  /// The first may begin within its ayah, and the last end within it.
  final List<String> ayahs;

  /// Before a whole surah.
  final String? basmala;

  bool has(AyahRef? ayah) =>
      ayah != null && ayah.compareTo(from) >= 0 && ayah.compareTo(to) <= 0;
}

class Dhikr {
  Dhikr.fromJson(Map<String, dynamic> json)
    : _only = DayPart.values.asNameMap()[json['when']],
      _morning = json['morning'] as String?,
      _evening = json['evening'] as String?,
      quran = [
        for (final passage in json['quran'] as List? ?? const [])
          Passage.fromJson(passage as Map<String, dynamic>),
      ],
      times = json['times'] as int,
      virtueAr = json['virtueAr'] as String? ?? '',
      virtueEn = json['virtueEn'] as String? ?? '',
      sourceAr = json['sourceAr'] as String,
      sourceEn = json['sourceEn'] as String;

  final DayPart? _only;
  final String? _morning;
  final String? _evening;

  /// In place of a [text].
  final List<Passage> quran;
  final int times;

  /// Empty when none is told.
  final String virtueAr;
  final String virtueEn;
  final String sourceAr;
  final String sourceEn;

  bool isOf(DayPart part) => _only == null || _only == part;

  /// Empty when it is from the Quran.
  String text(DayPart part) =>
      (part == DayPart.evening ? _evening ?? _morning : _morning ?? _evening) ??
      '';
}

class Dua {
  Dua.fromJson(Map<String, dynamic> json)
    : passage = Passage.fromJson(json),
      whoAr = json['whoAr'] as String? ?? '',
      whoEn = json['whoEn'] as String? ?? '';

  final Passage passage;

  /// Whose dua it was. Empty when that is not told.
  final String whoAr;
  final String whoEn;
}

class DuaGroup {
  DuaGroup.fromJson(Map<String, dynamic> json)
    : nameAr = json['ar'] as String,
      nameEn = json['en'] as String,
      duas = [
        for (final dua in json['duas'] as List)
          Dua.fromJson(dua as Map<String, dynamic>),
      ];

  final String nameAr;
  final String nameEn;
  final List<Dua> duas;
}

/// Made by `tool/adhkar/make.py`.
Future<List<Dhikr>> loadAdhkar() async => [
  for (final dhikr in await _list('adhkar'))
    Dhikr.fromJson(dhikr as Map<String, dynamic>),
];

Future<List<DuaGroup>> loadDuas() async => [
  for (final group in await _list('duas'))
    DuaGroup.fromJson(group as Map<String, dynamic>),
];

Future<List<dynamic>> _list(String name) async =>
    jsonDecode(await rootBundle.loadString('assets/adhkar/$name.json'))
        as List<dynamic>;

/// How often each dhikr was said, by its place in its part's list.
typedef AdhkarCounts = Map<DayPart, Map<int, int>>;

/// What was said of today's adhkar. The next day starts anew.
class AdhkarCountsCubit extends Cubit<AdhkarCounts> {
  AdhkarCountsCubit(this._store, {this._now = DateTime.now}) : super(const {}) {
    final json = _store.read(_key);
    if (json is! Map || json['day'] != _today) return;
    emit({
      for (final part in DayPart.values)
        part: {
          if (json[part.name] case final Map<Object?, Object?> counts)
            for (final MapEntry(:key, :value) in counts.entries)
              if ((int.tryParse('$key'), value) case (
                final int dhikr,
                final int count,
              ))
                dhikr: count,
        },
    });
    _day = _today;
  }

  static const _key = 'adhkar_counts';
  final Store _store;
  final DateTime Function() _now;
  late String _day = _today;

  /// The night belongs to the day before it.
  String get _today {
    final day = _now().subtract(const Duration(hours: 3));
    return '${day.year}-${day.month}-${day.day}';
  }

  DayPart get part => DayPart.at(_now().hour);

  /// The app may have been open since yesterday.
  void refresh() {
    if (_day == _today) return;
    _day = _today;
    emit(const {});
  }

  /// One more of [dhikr], until [times].
  void say(DayPart part, int dhikr, int times) {
    refresh();
    final counts = state[part] ?? const {};
    _set(part, {...counts, dhikr: min((counts[dhikr] ?? 0) + 1, times)});
  }

  void restart(DayPart part) {
    refresh();
    _set(part, const {});
  }

  void _set(DayPart part, Map<int, int> counts) {
    emit({...state, part: counts});
    _store.write(_key, {
      'day': _day,
      for (final MapEntry(:key, :value) in state.entries)
        key.name: {
          for (final count in value.entries) '${count.key}': count.value,
        },
    });
  }
}
