import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/photo_library_provider.dart';
import 'home_tab_content.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'review_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialTabIndex = 0});

  final int initialTabIndex;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>  {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTabIndex;
  }

  void _openScreen(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<PhotoLibraryProvider>();
    final auth = context.watch<AuthProvider>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final pending = library.pendingCount;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.brandGold, AppTheme.deepTeal],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.deepTeal.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.camera_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _currentIndex == 0
                        ? AppConstants.appName
                        : _currentIndex == 1
                            ? 'Cameraman Profile'
                            : 'App Settings',
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    auth.isLoggedIn
                        ? 'Cameraman: ${auth.displayName}'
                        : 'Pro Studio & Tethering Bridge',
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall?.copyWith(
                      color: auth.isLoggedIn
                          ? AppTheme.brandGold
                          : scheme.onSurfaceVariant,
                      fontSize: 10,
                      fontWeight: auth.isLoggedIn ? FontWeight.w700 : FontWeight.w400,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (_currentIndex == 0) ...[
            IconButton(
              tooltip: 'Review Staged Media',
              icon: Badge(
                isLabelVisible: pending > 0,
                label: Text(
                  '$pending',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 10),
                ),
                backgroundColor: AppTheme.brandGold,
                textColor: AppTheme.darkWarmContrast,
                child: const Icon(Icons.photo_library_outlined, size: 22),
              ),
              onPressed: () => _openScreen(const ReviewScreen()),
            ),
          ],
          if (auth.isLoggedIn)
            PopupMenuButton<String>(
              tooltip: 'Account Options',
              icon: CircleAvatar(
                radius: 15,
                backgroundColor: AppTheme.brandGold.withValues(alpha: 0.2),
                child: Text(
                  auth.displayName.isNotEmpty
                      ? auth.displayName[0].toUpperCase()
                      : 'C',
                  style: const TextStyle(
                    color: AppTheme.brandGold,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              onSelected: (value) async {
                if (value == 'profile') {
                  setState(() {
                    _currentIndex = 1;
                  });
                } else if (value == 'settings') {
                  setState(() {
                    _currentIndex = 2;
                  });
                } else if (value == 'logout') {
                  await auth.logout();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Logged out of cameraman account')),
                    );
                  }
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'profile',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        auth.displayName,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                      if (auth.username != null)
                        Text(
                          '@${auth.username}',
                          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
                        ),
                      const Divider(),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'profile',
                  child: Row(
                    children: [
                      Icon(Icons.person_outline_rounded, size: 18),
                      SizedBox(width: 8),
                      Text('Profile Tab'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'settings',
                  child: Row(
                    children: [
                      Icon(Icons.settings_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('Settings Tab'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout_rounded, size: 18, color: Colors.redAccent),
                      SizedBox(width: 8),
                      Text('Log Out', style: TextStyle(color: Colors.redAccent)),
                    ],
                  ),
                ),
              ],
            )
          else if (_currentIndex != 1)
            TextButton.icon(
              onPressed: () => _openScreen(const LoginScreen()),
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Login'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          // Tab 0: Home Page
          HomeTabContent(
            onOpenScreen: _openScreen,
            onGoToProfile: () => setState(() => _currentIndex = 1),
          ),
          // Tab 1: Profile Page
          const ProfileScreen(isEmbedded: true),
          // Tab 2: Settings Page
          const SettingsScreen(isEmbedded: true),
        ],
      ),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () => _openScreen(const ReviewScreen()),
              icon: Badge(
                isLabelVisible: pending > 0,
                label: Text(
                  '$pending',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11),
                ),
                backgroundColor: AppTheme.brandGold,
                textColor: AppTheme.darkWarmContrast,
                child: const Icon(Icons.photo_library_rounded),
              ),
              label: const Text(
                'Review & Upload',
                style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.2),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: AppTheme.brandGold),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: AppTheme.brandGold),
            label: 'Profile',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded, color: AppTheme.brandGold),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
