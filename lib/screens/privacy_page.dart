import 'package:material_ui/material_ui.dart';

import '../app/privacy.dart';
import '../app/strings.dart';
import '../app/theme.dart';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    return Scaffold(
      appBar: AppBar(title: Text(s.privacy)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          24 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          for (final (title, text) in s.isArabic ? privacyAr : privacyEn) ...[
            if (title != null)
              Padding(
                padding: const EdgeInsets.only(top: 20, bottom: 4),
                child: Text(
                  title,
                  style: rubik(16, weight: 600, color: c.primary),
                ),
              ),
            Text(text, style: rubik(14.5, color: c.text, height: 1.7)),
          ],
        ],
      ),
    );
  }
}
