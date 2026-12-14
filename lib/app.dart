import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import 'features/admin/providers/admin_provider.dart';
import 'features/admin/screens/admin_bottom_shell.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/providers/theme_provider.dart';
import 'features/auth/screens/auth_gate.dart';
import 'features/explore/providers/destination_provider.dart';
import 'features/mitra/screens/mitra_bottom_shell.dart';
import 'features/trip/providers/trip_provider.dart';
import 'features/user_shell/user_bottom_shell.dart';
import 'theme/app_theme.dart';

class TravelMateApp extends StatelessWidget {
  const TravelMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider()..loadPreferences(),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(),
        ),
        ChangeNotifierProvider<DestinationProvider>(
          create: (_) => DestinationProvider(),
        ),
        ChangeNotifierProvider<TripProvider>(
          create: (_) => TripProvider(),
        ),
        ChangeNotifierProvider<AdminProvider>(
          create: (_) => AdminProvider(),
        ),
      ],
      child: Consumer2<ThemeProvider, AuthProvider>(
        builder: (context, themeProvider, authProvider, _) {
          final palette = AppPalette.of(themeProvider.brightness);

          return CupertinoApp(
            debugShowCheckedModeBanner: false,
            title: 'TravelMate',
            theme: palette.toCupertinoTheme(
              role: authProvider.currentUser?.role,
            ),
            home: AuthGate(
              userShellBuilder: (_) => const UserBottomShell(),
              mitraShellBuilder: (_) => const MitraBottomShell(),
              adminShellBuilder: (_) => const AdminBottomShell(),
            ),
          );
        },
      ),
    );
  }
}
