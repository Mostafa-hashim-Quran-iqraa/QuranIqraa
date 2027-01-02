import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../home/phone_widgets.dart';
import '../home/reminders_cubit.dart';
import '../home/widgets_cubit.dart';
import '../library/adhkar.dart';
import '../widgets/app_sheet.dart';
import '../widgets/controls.dart';
import '../widgets/quran_passage.dart';

/// The adhkar of the morning and the evening. It opens on those of now.
class AdhkarPage extends StatefulWidget {
  const AdhkarPage({super.key});

  @override
  State<AdhkarPage> createState() => _AdhkarPageState();
}

class _AdhkarPageState extends State<AdhkarPage> {
  late final _counts = context.read<AdhkarCountsCubit>()..refresh();
  late DayPart _part = _counts.part;
  final _adhkar = loadAdhkar();
  final _cards = <int, GlobalKey>{};

  void _say(List<Dhikr> adhkar, int i) {
    final said = _counts.state[_part]?[i] ?? 0;
    final times = adhkar[i].times;
    if (said >= times) return;
    _counts.say(_part, i, times);
    if (said + 1 < times) {
      unawaited(HapticFeedback.lightImpact());
      return;
    }
    unawaited(HapticFeedback.mediumImpact());
    final counts = _counts.state[_part] ?? const {};
    for (var next = i + 1; next < adhkar.length; next++) {
      if ((counts[next] ?? 0) >= adhkar[next].times) continue;
      if (_cards[next]?.currentContext case final card?) {
        unawaited(
          Scrollable.ensureVisible(
            card,
            alignment: 0.05,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOut,
          ),
        );
      }
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.adhkar)),
      body: FutureBuilder(
        future: _adhkar,
        builder: (context, loaded) {
          final all = loaded.data;
          if (all == null) return const SizedBox.shrink();
          final adhkar = [
            for (final dhikr in all)
              if (dhikr.isOf(_part)) dhikr,
          ];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Segments(
                  values: DayPart.values,
                  selected: _part,
                  label: s.dayPart,
                  icon: (part) => switch (part) {
                    DayPart.morning => Icons.wb_sunny_outlined,
                    DayPart.evening => Icons.nightlight_outlined,
                  },
                  onSelected: (part) => setState(() => _part = part),
                ),
              ),
              BlocBuilder<AdhkarCountsCubit, AdhkarCounts>(
                builder: (context, counts) => _Progress(
                  done: [
                    for (final (i, dhikr) in adhkar.indexed)
                      if ((counts[_part]?[i] ?? 0) >= dhikr.times) i,
                  ].length,
                  all: adhkar.length,
                  onRestart: () => _counts.restart(_part),
                ),
              ),
              Expanded(
                // All are built, so that the next one is there to go to.
                child: SingleChildScrollView(
                  key: ValueKey(_part),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    24 + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (context.read<WidgetsCubit>().available) ...[
                        const _ReminderRow(),
                        const SizedBox(height: 12),
                      ],
                      for (final (i, dhikr) in adhkar.indexed)
                        Padding(
                          key: _cards.putIfAbsent(i, GlobalKey.new),
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _DhikrCard(
                            dhikr: dhikr,
                            part: _part,
                            place: i,
                            onSay: () => _say(adhkar, i),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({
    required this.done,
    required this.all,
    required this.onRestart,
  });

  final int done;
  final int all;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  done == all ? s.adhkarAllDone : s.adhkarDone(done, all),
                  style: rubik(
                    13,
                    weight: 500,
                    color: done == all ? c.primary : c.textSoft,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: done / all,
                    minHeight: 5,
                    color: c.primary,
                    backgroundColor: c.field,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: s.startOver,
            onPressed: onRestart,
            icon: Icon(Icons.restart_alt_rounded, color: c.textSoft),
          ),
        ],
      ),
    );
  }
}

/// A tap anywhere on it counts one.
class _DhikrCard extends StatelessWidget {
  const _DhikrCard({
    required this.dhikr,
    required this.part,
    required this.place,
    required this.onSay,
  });

  final Dhikr dhikr;
  final DayPart part;
  final int place;
  final VoidCallback onSay;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final said = context.select<AdhkarCountsCubit, int>(
      (cubit) => cubit.state[part]?[place] ?? 0,
    );
    final done = said >= dhikr.times;
    final virtue = s.name(dhikr.virtueAr, dhikr.virtueEn);
    return Material(
      color: done ? c.primarySoft : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: BorderSide(color: done ? c.primaryLine : c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: done ? null : onSay,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, passage) in dhikr.quran.indexed) ...[
                if (i > 0) const SizedBox(height: 10),
                QuranPassage(passage),
              ],
              if (dhikr.quran.isEmpty)
                Text(
                  dhikr.text(part),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: rubik(19, color: c.text, height: 2),
                ),
              if (virtue.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(virtue, style: rubik(13, color: c.textSoft)),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.name(dhikr.sourceAr, dhikr.sourceEn),
                      style: rubik(12, color: c.textFaint),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    constraints: const BoxConstraints(minHeight: 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: done ? c.primary : c.goldSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: done
                        ? Icon(
                            Icons.check_rounded,
                            size: 22,
                            color: c.surface,
                            semanticLabel: s.done,
                          )
                        : Text(
                            s.saidOf(said, dhikr.times),
                            style: rubik(14, weight: 600, color: c.gold),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _clock(BuildContext context, int minutes) =>
    TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60).format(context);

class _ReminderRow extends StatefulWidget {
  const _ReminderRow();

  @override
  State<_ReminderRow> createState() => _ReminderRowState();
}

class _ReminderRowState extends State<_ReminderRow> {
  late final _cubit = context.read<RemindersCubit>();

  /// The reader may come back from the phone's settings.
  late final _lifecycle = AppLifecycleListener(
    onResume: () => unawaited(_cubit.load()),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
    unawaited(_cubit.load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    return BlocBuilder<RemindersCubit, AdhkarReminders?>(
      builder: (context, reminders) {
        final times = reminders?.times ?? const {};
        return RowsCard(
          children: [
            SettingRow(
              icon: Icons.notifications_none_rounded,
              title: s.adhkarReminder,
              hint: times.isEmpty
                  ? s.adhkarReminderOff
                  : [
                      for (final part in DayPart.values)
                        if (times[part] case final minutes?)
                          _clock(context, minutes),
                    ].join(' · '),
              enabled: reminders != null,
              trailing: Icon(Icons.chevron_right_rounded, color: c.textFaint),
              onTap: () => showAppSheet<void>(
                context,
                title: s.adhkarReminder,
                builder: (_) => const _ReminderSheet(),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ReminderSheet extends StatefulWidget {
  const _ReminderSheet();

  @override
  State<_ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<_ReminderSheet> {
  static const _usual = {
    DayPart.morning: 5 * 60 + 30,
    DayPart.evening: 17 * 60,
  };

  /// The one that a time out of its hours was chosen for.
  DayPart? _wrong;

  Future<void> _choose(DayPart part, int minutes) async {
    final cubit = context.read<RemindersCubit>();
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    if (time == null || !mounted) return;
    final right = DayPart.at(time.hour) == part;
    setState(() => _wrong = right ? null : part);
    if (right) await cubit.set(part, time.hour * 60 + time.minute);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final cubit = context.watch<RemindersCubit>();
    final reminders = cubit.state ?? const AdhkarReminders();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RowsCard(
            children: [
              for (final part in DayPart.values) ...[
                SettingRow.toggle(
                  icon: switch (part) {
                    DayPart.morning => Icons.wb_sunny_outlined,
                    DayPart.evening => Icons.nightlight_outlined,
                  },
                  title: s.dayPart(part),
                  value: reminders.times[part] != null,
                  onChanged: (on) {
                    setState(() => _wrong = null);
                    unawaited(cubit.set(part, on ? _usual[part] : null));
                  },
                ),
                if (reminders.times[part] case final minutes?)
                  SettingRow(
                    icon: Icons.schedule_rounded,
                    title: _clock(context, minutes),
                    trailing: Icon(Icons.edit_outlined, color: c.textFaint),
                    onTap: () => _choose(part, minutes),
                  ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          if (_wrong case final part?)
            Text(
              s.reminderRange(part),
              textAlign: TextAlign.center,
              style: rubik(13, color: c.danger),
            )
          else if (reminders.times.isNotEmpty && !reminders.allowed)
            TextButton(
              onPressed: cubit.openSettings,
              style: TextButton.styleFrom(foregroundColor: c.danger),
              child: Text(s.remindersForbidden, textAlign: TextAlign.center),
            )
          else
            Text(
              s.adhkarReminderHint,
              textAlign: TextAlign.center,
              style: rubik(13, color: c.textSoft),
            ),
        ],
      ),
    );
  }
}
