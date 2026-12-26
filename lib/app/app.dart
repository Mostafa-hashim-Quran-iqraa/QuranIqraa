import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/ayah_files.dart';
import '../audio/downloads_cubit.dart';
import '../audio/recitation_audio.dart';
import '../audio/recitation_cubit.dart';
import '../library/library.dart';
import '../mushaf/mushaf_cubit.dart';
import '../mushaf/mushaf_settings.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../screens/home_page.dart';
import '../screens/setup_page.dart';
import '../sdk/mushaf_sdk.dart';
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
    super.key,
  });

  final Store store;
  final AppSettingsCubit settings;
  final MushafSdk sdk;
  final AyahFiles files;
  final RecitationAudio audio;

  @override
  Widget build(BuildContext context) => RepositoryProvider.value(
    value: sdk,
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
        BlocProvider(create: (_) => RecitationCubit(store, audio: audio)),
        BlocProvider(create: (_) => DownloadsCubit(files)),
      ],
      child: BlocListener<MushafSettingsCubit, MushafSettings>(
        listenWhen: (a, b) => a.riwaya != b.riwaya,
        listener: (context, settings) {
          if (!settings.riwaya.playsRecitations) {
            context.read<RecitationCubit>().stop();
          }
          context.read<MushafCubit>().open(settings.riwaya);
        },
        child: BlocBuilder<AppSettingsCubit, AppSettings>(
          builder: (context, app) => MaterialApp(
            onGenerateTitle: (context) => 'قرآن إقراء',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: app.theme,
            locale: Locale(app.language),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: BlocBuilder<MushafCubit, MushafState>(
              buildWhen: (a, b) => a.index != b.index,
              builder: (context, state) =>
                  state.index == null ? const SetupPage() : const HomePage(),
            ),
          ),
        ),
      ),
    ),
  );
}
