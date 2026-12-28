import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import 'feature_row.dart';

/// Screen content shown when user is logged out, offering sign in, registration, and feature overview.
class LoggedOutHub extends StatelessWidget {
  const LoggedOutHub({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.deepTeal,
                  Color(0xFF132024),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.brandGold.withValues(alpha: 0.15),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.brandGold.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.account_circle_outlined,
                    size: 64,
                    color: AppTheme.brandGold,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Cameraman Studio Access',
                  textAlign: TextAlign.center,
                  style: text.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sign in or create a cameraman account to manage profile credentials, track media upload telemetry, and enable presigned S3 transfers.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                    color: Colors.white70,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const LoginScreen(),
                            ),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.brandGold,
                          foregroundColor: AppTheme.darkWarmContrast,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        icon: const Icon(Icons.login_rounded),
                        label: const Text(
                          'Sign In',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const RegisterScreen(),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: AppTheme.brandGold),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        icon: const Icon(Icons.person_add_rounded),
                        label: const Text(
                          'Register',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.shield_outlined, color: scheme.primary),
                    const SizedBox(width: 12),
                    Text(
                      'Account Features',
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const Divider(),
                const FeatureRow(
                  icon: Icons.key_rounded,
                  title: 'Presigned S3 Authentication',
                  subtitle: 'Secure direct-to-cloud upload tokens for DSLR RAW & JPEG media',
                ),
                const FeatureRow(
                  icon: Icons.badge_outlined,
                  title: 'Cameraman Telemetry',
                  subtitle: 'Track staged vs uploaded photos linked to your user profile',
                ),
                const FeatureRow(
                  icon: Icons.sync_rounded,
                  title: 'Multi-Device Credentials',
                  subtitle: 'Sync auth tokens across studio devices',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
