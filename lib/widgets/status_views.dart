import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';

/// In place of the pages while they load. [progress] is 0–1, or null.
class MushafLoading extends StatelessWidget {
  const MushafLoading({
    required this.background,
    required this.color,
    this.progress,
    this.alignment = Alignment.center,
    super.key,
  });

  final double? progress;
  final Alignment alignment;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: background,
    child: Align(
      alignment: alignment,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 40,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 3,
              color: color,
              backgroundColor: color.withValues(alpha: 0.15),
            ),
          ),
          if (progress case final progress?) ...[
            const SizedBox(height: 12),
            Text(
              '${(progress * 100).round()}%',
              style: rubik(14, weight: 500, color: color),
            ),
          ],
        ],
      ),
    ),
  );
}

class LoadFailed extends StatelessWidget {
  const LoadFailed({
    required this.onRetry,
    this.color,
    this.alignment = Alignment.center,
    super.key,
  });

  final Alignment alignment;

  final VoidCallback onRetry;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final color = this.color ?? context.palette.text;
    return Align(
      alignment: alignment,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 44, color: color),
            const SizedBox(height: 16),
            Text(s.loadFailed, style: rubik(17, weight: 600, color: color)),
            const SizedBox(height: 4),
            Text(
              s.checkConnection,
              textAlign: TextAlign.center,
              style: rubik(14, color: color.withValues(alpha: 0.75)),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: onRetry, child: Text(s.retry)),
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    this.hint,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: c.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: c.primary),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: rubik(16, weight: 600, color: c.text),
            ),
            if (hint case final hint?) ...[
              const SizedBox(height: 6),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: rubik(14, color: c.textSoft),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
