import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../admin/providers/admin_provider.dart';
import '../../explore/providers/destination_provider.dart';
import '../../mitra/screens/mitra_pending_screen.dart';
import '../../trip/providers/trip_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';
import 'splash_screen.dart';

/// Gerbang autentikasi dan otorisasi 3 role (`user`, `mitra`, `admin`).
class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.userShellBuilder,
    required this.mitraShellBuilder,
    required this.adminShellBuilder,
  });

  final WidgetBuilder userShellBuilder;
  final WidgetBuilder mitraShellBuilder;
  final WidgetBuilder adminShellBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final auth = context.watch<AuthProvider>();

    if (!theme.preferencesLoaded || auth.status == AuthStatus.initializing) {
      return const SplashScreen();
    }

    if (!theme.onboardingCompleted) {
      return OnboardingScreen(onFinished: theme.completeOnboarding);
    }

    final uid = auth.currentUser?.uid;
    final isAdmin = auth.status == AuthStatus.authenticatedAdmin;
    final isUser = auth.status == AuthStatus.authenticatedUser;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      context.read<DestinationProvider>().bindSession(
            uid: uid,
            isAdmin: isAdmin,
          );
      context.read<TripProvider>().bindUser(isUser ? uid : null);
      context.read<AdminProvider>().bindAdmin(isAdmin);
    });

    switch (auth.status) {
      case AuthStatus.initializing:
        return const SplashScreen();
      case AuthStatus.unauthenticated:
        return const LoginScreen();
      case AuthStatus.authenticatedUser:
        return userShellBuilder(context);
      case AuthStatus.authenticatedMitraPending:
        return const MitraPendingScreen();
      case AuthStatus.authenticatedMitra:
        return mitraShellBuilder(context);
      case AuthStatus.authenticatedAdmin:
        return adminShellBuilder(context);
    }
  }
}
