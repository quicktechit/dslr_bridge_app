import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

class StudioDashboard extends StatelessWidget {
  const StudioDashboard({
    super.key,
    required this.pending,
    required this.uploaded,
    required this.failed,
    required this.total,
  });

  final int pending;
  final int uploaded;
  final int failed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  const Color(0xFF1F353C),
                  const Color(0xFF132328),
                ]
              : [
                  const Color(0xFFFAF4E8),
                  const Color(0xFFEEF5F7),
                ],
        ),
        border: Border.all(
          color: isDark
              ? scheme.outlineVariant.withValues(alpha: 0.8)
              : scheme.outlineVariant,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brandGold.withValues(alpha: isDark ? 0.08 : 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: pending > 0
                      ? AppTheme.amberGold
                      : AppTheme.emeraldGreen,
                  boxShadow: [
                    BoxShadow(
                      color: (pending > 0
                              ? AppTheme.amberGold
                              : AppTheme.emeraldGreen)
                          .withValues(alpha: 0.6),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'STUDIO MEDIA DASHBOARD',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$total Total Staged',
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              StatItem(
                label: 'Pending Upload',
                value: '$pending',
                color: AppTheme.amberGold,
                icon: Icons.cloud_upload_outlined,
              ),
              Container(
                height: 36,
                width: 1,
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
              StatItem(
                label: 'Uploaded',
                value: '$uploaded',
                color: AppTheme.emeraldGreen,
                icon: Icons.check_circle_outline_rounded,
              ),
              Container(
                height: 36,
                width: 1,
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
              StatItem(
                label: 'Failed',
                value: '$failed',
                color: scheme.error,
                icon: Icons.error_outline_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class StatItem extends StatelessWidget {
  const StatItem({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                value,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
