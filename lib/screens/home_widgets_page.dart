import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../home/phone_widgets.dart';
import '../home/widgets_cubit.dart';
import '../widgets/controls.dart';

/// The home screen widgets: how each looks, and a button that adds it.
class HomeWidgetsPage extends StatefulWidget {
  const HomeWidgetsPage({super.key});

  @override
  State<HomeWidgetsPage> createState() => _HomeWidgetsPageState();
}

class _HomeWidgetsPageState extends State<HomeWidgetsPage> {
  @override
  void initState() {
    super.initState();
    unawaited(context.read<WidgetsCubit>().load());
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final cubit = context.watch<WidgetsCubit>();
    final settings = cubit.state.settings;
    return Scaffold(
      appBar: AppBar(title: Text(s.widgets)),
      body: settings == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                24 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              children: [
                for (final kind in WidgetKind.values) ...[
                  SectionTitle(s.widgetName(kind)),
                  _Preview(picture: cubit.state.previews[kind], kind: kind),
                  const SizedBox(height: 10),
                  Segments(
                    values: WidgetStyle.values,
                    selected: settings.style(kind),
                    label: s.widgetStyle,
                    onSelected: (style) => cubit.setStyle(kind, style),
                  ),
                  if (settings.canPin) ...[
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: () => cubit.add(kind),
                      icon: const Icon(Icons.add_rounded),
                      label: Text(s.addWidget),
                    ),
                  ],
                ],
                if (!settings.canPin) ...[
                  SectionTitle(s.addWidget),
                  Text(s.addWidgetSteps, style: rubik(14, color: c.textSoft)),
                ],
                SectionTitle(s.ayahChange),
                Segments(
                  values: AyahChange.values,
                  selected: settings.change,
                  label: s.ayahChangeName,
                  onSelected: cubit.setChange,
                ),
                const SizedBox(height: 8),
                Text(s.ayahChangeHint, style: rubik(12.5, color: c.textSoft)),
              ],
            ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.picture, required this.kind});

  final Uint8List? picture;
  final WidgetKind kind;

  @override
  Widget build(BuildContext context) => Container(
    height: 186,
    padding: const EdgeInsets.all(16),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(cardRadius),
      // Like a home screen behind it, for the clear style.
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF8FB3C6), Color(0xFFD9C5A0), Color(0xFF7F936F)],
      ),
    ),
    child: switch (picture) {
      final picture? => Image.memory(
        picture,
        gaplessPlayback: true,
        semanticLabel: S.of(context).widgetName(kind),
        errorBuilder: (_, _, _) => const SizedBox(),
      ),
      null => const SizedBox(),
    },
  );
}
