import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

/// Gatekeeper widget that restricts app usage to authenticated cameramen.
/// If user is not logged in, presents [LoginScreen].
/// Once authenticated, unlocks [HomeScreen].
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isLoggedIn) {
      return const LoginScreen();
    }

    return const HomeScreen();
  }
}
