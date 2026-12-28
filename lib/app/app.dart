import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/ayah_files.dart';
import '../audio/downloads_cubit.dart';
import '../audio/recitation_audio.dart';
import '../audio/recitation_cubit.dart';
import '../audio/reciters_cubit.dart';
import '../home/lock_cubit.dart';
import '../home/phone_widgets.dart';
import '../home/widgets_cubit.dart';
import '../home/widgets_link.dart';
import '../library/library.dart';
import '../mushaf/mushaf_cubit.dart';
import '../mushaf/mushaf_settings.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../screens/home_page.dart';
import '../screens/setup_page.dart';
import '../sdk/mushaf_sdk.dart';
import '../voice/voice_ear.dart';
import '../voice/voice_model_cubit.dart';
import 'app_settings.dart';
import 'store.dart';
import 'theme.dart';

class QuranApp extends StatelessWidget {
  const QuranApp({
    required this.store,
    required this.settings,
    required this.sdk,
    required this.files,
    required this.audio,
    required this.reciters,
    required this.voiceModel,
    required this.ear,
    this.widgets,
    super.key,
  });

  final Store store;
  final AppSettingsCubit settings;
  final MushafSdk sdk;
  final AyahFiles files;
  final RecitationAudio audio;
  final RecitersCubit reciters;
  final VoiceModelCubit voiceModel;
  final VoiceEar ear;

  /// Null on iOS.
  final PhoneWidgets? widgets;

  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider.value(value: sdk),
      RepositoryProvider.value(value: ear),
      RepositoryProvider.value(value: store),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider.value(value: settings),
        BlocProvider(
          create: (_) => MushafSettingsCubit(store, available: sdk.available),
        ),
        BlocProvider(
          create: (context) =>
              MushafCubit(sdk)
                ..open(context.read<MushafSettingsCubit>().state.riwaya),
        ),
        BlocProvider(create: (_) => LibraryCubit(store)),
        BlocProvider.value(value: reciters),
        BlocProvider(
          create: (_) => RecitationCubit(
            store,
            audio: audio,
            reciters: reciters.state.list,
          ),
        ),
        BlocProvider(create: (_) => DownloadsCubit(files)),
        BlocProvider.value(value: voiceModel),
        BlocProvider(create: (_) => WidgetsCubit(widgets)),
        if (widgets case final phone?)
          BlocProvider(create: (_) => LockCubit(phone)),
      ],
      child: BlocListener<MushafSettingsCubit, MushafSettings>(
        listenWhen: (a, b) => a.riwaya != b.riwaya,
        listener: (context, settings) {
          if (!settings.riwaya.playsRecitations) {
            context.read<RecitationCubit>().stop();
          }
          context.read<MushafCubit>().open(settings.riwaya);
        },
        child: _GoesOn(
          child: WidgetsLink(
            widgets: widgets,
            builder: (navigator) => BlocBuilder<AppSettingsCubit, AppSettings>(
              builder: (context, app) => MaterialApp(
                navigatorKey: navigator,
                onGenerateTitle: (context) => 'مصحف إقراء',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: app.theme,
                locale: Locale(app.language),
                supportedLocales: const [Locale('ar'), Locale('en')],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                home: BlocBuilder<MushafCubit, MushafState>(
                  buildWhen: (a, b) => a.index != b.index,
                  builder: (context, state) => state.index == null
                      ? const SetupPage()
                      : const HomePage(),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Downloads that were cut while the phone was locked go on when it is opened.
class _GoesOn extends StatefulWidget {
  const _GoesOn({required this.child});

  final Widget child;

  @override
  State<_GoesOn> createState() => _GoesOnState();
}

class _GoesOnState extends State<_GoesOn> {
  late final _lifecycle = AppLifecycleListener(
    onResume: () {
      // Not in `main`: without a screen its answer never comes.
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
      final mushaf = context.read<MushafCubit>();
      if (mushaf.state.failed) mushaf.retry();
      unawaited(context.read<VoiceModelCubit>().goOn());
      context.read<DownloadsCubit>().goOn();
      unawaited(context.read<RecitersCubit>().load());
    },
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    unawaited(context.read<RecitersCubit>().load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<RecitersCubit, RecitersState>(
        listener: (context, state) =>
            context.read<RecitationCubit>().update(state.list),
        child: widget.child,
      );
}
