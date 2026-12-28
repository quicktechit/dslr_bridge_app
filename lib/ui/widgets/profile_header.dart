import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/cameraman_profile.dart';
import 'badge_chip.dart';

/// Redesigned studio profile banner with avatar, badges, and user info.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.profile});

  final CameramanProfile profile;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppTheme.brandGold.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepTeal.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Banner gradient accent header
          Container(
            height: 84,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.brandGold.withValues(alpha: 0.35),
                  AppTheme.deepTeal,
                  AppTheme.electricCyan.withValues(alpha: 0.4),
                ],
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -42),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  // Glowing avatar ring
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [AppTheme.brandGold, AppTheme.electricCyan],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.brandGold.withValues(alpha: 0.4),
                              blurRadius: 16,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 42,
                          backgroundColor: scheme.surfaceContainerHigh,
                          child: Text(
                            profile.fullName.isNotEmpty
                                ? profile.fullName[0].toUpperCase()
                                : 'C',
                            style: text.headlineMedium?.copyWith(
                              color: AppTheme.brandGold,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppTheme.emeraldGreen,
                          shape: BoxShape.circle,
                          border: Border.all(color: scheme.surfaceContainer, width: 2),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    profile.fullName,
                    textAlign: TextAlign.center,
                    style: text.headlineSmall?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.brandGold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppTheme.brandGold.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      '@${profile.username}',
                      style: text.bodySmall?.copyWith(
                        color: AppTheme.brandGold,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  // Metadata Badges
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      BadgeChip(
                        icon: Icons.verified_user_rounded,
                        label: profile.isActive ? 'Active Cameraman' : 'Inactive',
                        color: profile.isActive ? AppTheme.emeraldGreen : scheme.outline,
                      ),
                      if (profile.isStaff)
                        const BadgeChip(
                          icon: Icons.admin_panel_settings_rounded,
                          label: 'Staff Administrator',
                          color: AppTheme.brandGold,
                        )
                      else
                        const BadgeChip(
                          icon: Icons.camera_alt_rounded,
                          label: 'Camera Operator',
                          color: AppTheme.wifiColor,
                        ),
                      BadgeChip(
                        icon: Icons.tag_rounded,
                        label: 'ID: ${profile.id}',
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
