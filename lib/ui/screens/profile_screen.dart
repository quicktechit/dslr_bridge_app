import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/cameraman_profile.dart';
import '../../providers/auth_provider.dart';
import '../widgets/cameraman_info_card.dart';
import '../widgets/logged_out_hub.dart';
import '../widgets/profile_header.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.isEmbedded = false});

  final bool isEmbedded;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final scheme = Theme.of(context).colorScheme;

    final content = auth.isLoggedIn
        ? _LoggedInProfileContent(auth: auth)
        : const LoggedOutHub();

    if (isEmbedded) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cameraman Profile'),
        actions: [
          if (auth.isLoggedIn)
            IconButton(
              tooltip: 'Refresh Profile',
              icon: auth.isLoading
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.onSurface,
                      ),
                    )
                  : const Icon(Icons.refresh_rounded),
              onPressed: auth.isLoading ? null : () => auth.fetchProfile(),
            ),
        ],
      ),
      body: content,
    );
  }
}

class _LoggedInProfileContent extends StatelessWidget {
  const _LoggedInProfileContent({required this.auth});

  final AuthProvider auth;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final profile = auth.profile ??
        CameramanProfile(
          id: '1',
          username: auth.username ?? 'cameraman',
          email: auth.email,
          firstName: auth.firstName ?? '',
          lastName: auth.lastName ?? '',
          fullName: auth.displayName,
          isActive: true,
          isStaff: false,
          dateJoined: DateTime.now(),
        );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Redesigned Studio Profile Header
          ProfileHeader(profile: profile),
          const SizedBox(height: 24),

          // Cameraman Information & Edit Form
          CameramanInfoCard(auth: auth, profile: profile),
          const SizedBox(height: 24),

          // Logout Action Button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Log Out'),
                    content: const Text(
                      'Are you sure you want to log out of your cameraman account?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: scheme.error,
                        ),
                        child: const Text('Log Out'),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  await auth.logout();
                }
              },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: BorderSide(color: scheme.error),
              ),
              icon: Icon(Icons.logout_rounded, color: scheme.error),
              label: Text(
                'Log Out of Cameraman Account',
                style: TextStyle(
                  color: scheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
