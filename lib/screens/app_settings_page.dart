import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../app/app_settings.dart';
import '../app/links.dart';
import '../app/strings.dart';
import '../app/theme.dart';
import '../home/widgets_cubit.dart';
import '../library/library.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../widgets/app_sheet.dart';
import '../widgets/controls.dart';
import 'about_iqraa_page.dart';
import 'home_widgets_page.dart';
import 'lock_ayah_page.dart';
import 'mushaf_settings_page.dart';
import 'privacy_page.dart';
import 'voice_search_page.dart';

class AppSettingsPage extends StatelessWidget {
  const AppSettingsPage({super.key});

  Future<void> _export(BuildContext context) => SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(
          utf8.encode(context.read<LibraryCubit>().export()),
          mimeType: 'application/json',
        ),
      ],
      fileNameOverrides: ['quran-iqraa-bookmarks.json'],
    ),
  );

  Future<void> _import(BuildContext context) async {
    final s = S.of(context);
    final cubit = context.read<LibraryCubit>();
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'JSON',
          extensions: ['json'],
          mimeTypes: ['application/json', 'application/octet-stream'],
          uniformTypeIdentifiers: ['public.json'],
        ),
      ],
    );
    if (file == null) return;
    int? added;
    try {
      added = cubit.import(await file.readAsString());
    } on Exception {
      added = null;
    }
    if (!context.mounted) return;
    showMessage(context, added == null ? s.importFailed : s.imported(added));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final cubit = context.watch<AppSettingsCubit>();
    final settings = cubit.state;
    final riwaya = context.select(
      (MushafSettingsCubit cubit) => cubit.state.riwaya,
    );
    final arrow = Icon(Icons.chevron_right_rounded, color: c.textFaint);
    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          24 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          RowsCard(
            children: [
              SettingRow(
                icon: Icons.menu_book_rounded,
                title: s.mushafSettings,
                hint: s.name(riwaya.nameAr, riwaya.nameEn),
                trailing: arrow,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MushafSettingsPage(),
                  ),
                ),
              ),
            ],
          ),
          SectionTitle(s.appearance),
          Segments(
            values: const [ThemeMode.system, ThemeMode.light, ThemeMode.dark],
            selected: settings.theme,
            label: (mode) => switch (mode) {
              ThemeMode.system => s.asPhone,
              ThemeMode.light => s.light,
              ThemeMode.dark => s.dark,
            },
            onSelected: cubit.selectTheme,
          ),
          SectionTitle(s.language),
          Segments(
            values: const ['ar', 'en'],
            selected: settings.language,
            label: (language) => language == 'ar' ? 'العربية' : 'English',
            onSelected: cubit.selectLanguage,
          ),
          SectionTitle(s.reading),
          RowsCard(
            children: [
              SettingRow.toggle(
                icon: Icons.lightbulb_outline_rounded,
                title: s.keepAwake,
                value: settings.keepAwake,
                onChanged: cubit.keepAwake,
              ),
              // iOS does not give the volume keys to apps.
              if (Theme.of(context).platform == TargetPlatform.android)
                SettingRow.toggle(
                  icon: Icons.volume_up_outlined,
                  title: s.volumeKeys,
                  value: settings.volumeKeys,
                  onChanged: cubit.turnWithVolumeKeys,
                ),
            ],
          ),
          if (context.read<WidgetsCubit>().available) ...[
            SectionTitle(s.homeAndLock),
            RowsCard(
              children: [
                SettingRow(
                  icon: Icons.widgets_outlined,
                  title: s.widgets,
                  hint: s.widgetsHint,
                  trailing: arrow,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const HomeWidgetsPage(),
                    ),
                  ),
                ),
                SettingRow(
                  icon: Icons.lock_outline_rounded,
                  title: s.lockAyah,
                  hint: s.lockAyahHint,
                  trailing: arrow,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LockAyahPage(),
                    ),
                  ),
                ),
              ],
            ),
          ],
          SectionTitle(s.backup),
          RowsCard(
            children: [
              SettingRow(
                icon: Icons.upload_rounded,
                title: s.export,
                onTap: () => _export(context),
              ),
              SettingRow(
                icon: Icons.download_rounded,
                title: s.import,
                onTap: () => _import(context),
              ),
            ],
          ),
          SectionTitle(s.about),
          RowsCard(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Image.asset('assets/logo.png', height: 48),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        s.aboutText,
                        style: rubik(13, color: c.textSoft),
                      ),
                    ),
                  ],
                ),
              ),
              Builder(
                builder: (context) => SettingRow(
                  icon: Icons.share_rounded,
                  title: s.shareApp,
                  hint: s.shareAppHint,
                  onTap: () {
                    final box = context.findRenderObject()! as RenderBox;
                    shareApp(s, box.localToGlobal(Offset.zero) & box.size);
                  },
                ),
              ),
              SettingRow(
                icon: Icons.info_outline_rounded,
                title: s.aboutIqraa,
                trailing: arrow,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AboutIqraaPage(),
                  ),
                ),
              ),
              SettingRow(
                icon: Icons.mic_none_rounded,
                title: s.voiceNotice,
                onTap: () => showAppSheet<void>(
                  context,
                  title: s.voiceNotice,
                  builder: (_) =>
                      const SingleChildScrollView(child: VoiceNotice()),
                ),
              ),
              SettingRow(
                icon: Icons.privacy_tip_outlined,
                title: s.privacy,
                trailing: arrow,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const PrivacyPage()),
                ),
              ),
              SettingRow(
                icon: Icons.description_outlined,
                title: s.licenses,
                trailing: arrow,
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: s.appName,
                ),
              ),
              const _VersionRow(),
            ],
          ),
        ],
      ),
    );
  }
}

/// As Google Play shows it, with the number of the build.
class _VersionRow extends StatefulWidget {
  const _VersionRow();

  @override
  State<_VersionRow> createState() => _VersionRowState();
}

class _VersionRowState extends State<_VersionRow> {
  final _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _info,
    builder: (context, info) => SettingRow(
      icon: Icons.new_releases_outlined,
      title: S.of(context).version,
      trailing: Text(
        switch (info.data) {
          final info? => '${info.version} (${info.buildNumber})',
          null => '',
        },
        textDirection: TextDirection.ltr,
        style: rubik(14, color: context.palette.textSoft),
      ),
    ),
  );
}
