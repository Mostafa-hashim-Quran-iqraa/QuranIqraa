import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/links.dart';
import '../app/strings.dart';
import '../app/theme.dart';
import '../widgets/controls.dart';

/// The company. Its facts are those of quraniqraa.com (2026-12-26).
class AboutIqraaPage extends StatelessWidget {
  const AboutIqraaPage({super.key});

  Future<void> _open(BuildContext context, String link) async {
    final failed = S.of(context).linkFailed;
    bool opened;
    try {
      opened = await launchUrl(
        Uri.parse(link),
        mode: LaunchMode.externalApplication,
      );
    } on Exception {
      opened = false;
    }
    if (!opened && context.mounted) showMessage(context, failed);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final arrow = Icon(Icons.open_in_new_rounded, size: 20, color: c.textFaint);
    Widget paragraph(String text) =>
        Text(text, style: rubik(14.5, color: c.text, height: 1.7));
    return Scaffold(
      appBar: AppBar(title: Text(s.aboutIqraa)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          24 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF07382B), Color(0xFF0B5642)],
              ),
              borderRadius: BorderRadius.circular(cardRadius),
            ),
            child: Column(
              children: [
                Image.asset('assets/logo.png', height: 84),
                const SizedBox(height: 14),
                Text(
                  s.companyName,
                  textAlign: TextAlign.center,
                  style: rubik(19, weight: 700, color: Palette.onDeep),
                ),
                const SizedBox(height: 6),
                Text(
                  s.companyLine,
                  textAlign: TextAlign.center,
                  style: rubik(14, color: Palette.goldOnDeep),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    for (final (number, label) in [
                      ('+1000', s.teachers),
                      ('190', s.countries),
                      ('+8M', s.sessions),
                    ])
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              number,
                              textDirection: TextDirection.ltr,
                              style: rubik(
                                20,
                                weight: 700,
                                color: Palette.onDeep,
                              ),
                            ),
                            Text(
                              label,
                              style: rubik(12.5, color: Palette.goldOnDeep),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          SectionTitle(s.whoWeAre),
          paragraph(s.companyAbout),
          const SizedBox(height: 10),
          paragraph(s.companyVision),
          SectionTitle(s.whatWeOffer),
          RowsCard(
            children: [
              for (final (icon, text) in [
                (Icons.videocam_outlined, s.offerLive),
                (Icons.verified_outlined, s.offerTeachers),
                (Icons.auto_stories_outlined, s.offerReadings),
                (Icons.groups_outlined, s.offerEveryone),
                (Icons.schedule_rounded, s.offerTime),
              ])
                SettingRow(icon: icon, title: text),
            ],
          ),
          SectionTitle(s.ourApps),
          RowsCard(
            children: [
              for (final app in iqraaApps)
                SettingRow(
                  title: s.name(app.nameAr, app.nameEn),
                  hint: s.name(app.aboutAr, app.aboutEn),
                  trailing: arrow,
                  onTap: () => _open(context, ios ? app.ios : app.android),
                ),
            ],
          ),
          SectionTitle(s.companyDetails),
          RowsCard(
            children: [
              SettingRow(
                icon: Icons.location_on_outlined,
                title: s.headOffice,
                hint: s.riyadh,
              ),
              SettingRow(
                icon: Icons.badge_outlined,
                title: s.commercialRegister,
                hint: '1010562765',
              ),
              SettingRow(
                icon: Icons.account_balance_outlined,
                title: s.chamber,
                hint: '486697',
              ),
              SettingRow(
                icon: Icons.language_rounded,
                title: s.site,
                hint: 'quraniqraa.com',
                trailing: arrow,
                onTap: () => _open(context, iqraaSite),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
