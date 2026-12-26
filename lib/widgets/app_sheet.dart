import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../mushaf/mushaf_settings_cubit.dart';

/// A card floating at the bottom, with its title and a close button.
///
/// [overMushaf] takes the page's light or dark instead of the app's, and
/// follows it while the sheet is open. [clear] leaves what is behind as it is.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  bool overMushaf = false,
  bool clear = false,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  barrierColor: clear ? Colors.transparent : const Color(0x66000000),
  builder: (context) {
    final card = _Card(title: title, builder: builder);
    return overMushaf ? MushafTheme(child: card) : card;
  },
);

/// The theme of the page's own light.
class MushafTheme extends StatelessWidget {
  const MushafTheme({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
    data: context.select<MushafSettingsCubit, bool>((c) => c.state.night)
        ? AppTheme.dark
        : AppTheme.light,
    child: child,
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.builder});

  final String title;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Padding(
      // Above the keyboard.
      padding: MediaQuery.viewInsetsOf(context),
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Material(
              color: c.surface,
              elevation: 6,
              shadowColor: const Color(0x40000000),
              borderRadius: BorderRadius.circular(28),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 48),
                        Expanded(
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: rubik(17, weight: 600, color: c.text),
                          ),
                        ),
                        IconButton(
                          tooltip: S.of(context).close,
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(Icons.close_rounded, color: c.textSoft),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Flexible(child: Builder(builder: builder)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
