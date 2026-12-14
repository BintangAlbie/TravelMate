import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../shared/widgets/app_modal_sheet.dart';
import '../../theme/app_theme.dart';
import '../auth/providers/theme_provider.dart';
import '../explore/screens/explore_screen.dart';
import '../home/screens/home_screen.dart';
import '../maps/screens/maps_route_screen.dart';
import '../profile/screens/profile_screen.dart';
import '../reports/screens/report_screen.dart';
import '../trip/screens/my_trip_screen.dart';

/// Navigasi utama Role User (5 tab Liquid Glass).
class UserBottomShell extends StatefulWidget {
  const UserBottomShell({super.key});

  @override
  State<UserBottomShell> createState() => _UserBottomShellState();
}

class _UserBottomShellState extends State<UserBottomShell> {
  int _selectedTab = 0;

  static const _titles = [
    'TravelMate',
    'Jelajah',
    'Perjalanan',
    'Laporan',
    'Profil',
  ];

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final theme = context.watch<ThemeProvider>();

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      resizeToAvoidBottomInset: false,
      appBar: GlassAppBar(
        title: Text(
          _titles[_selectedTab],
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          GlassIconButton(
            icon: Icon(
              CupertinoIcons.map,
              size: 19,
              color: palette.textPrimary,
            ),
            onPressed: () {
              Navigator.of(context).push(
                CupertinoPageRoute<void>(
                  builder: (_) => const MapsRouteScreen(),
                ),
              );
            },
          ),
          GlassIconButton(
            icon: Icon(
              theme.isDark ? CupertinoIcons.sun_max : CupertinoIcons.moon,
              size: 19,
              color: palette.textPrimary,
            ),
            onPressed: theme.toggleTheme,
          ),
        ],
      ),
      bottomBar: GlassTabBar.bottom(
        selectedIndex: _selectedTab,
        onTabSelected: (index) {
          dismissKeyboard();
          setState(() => _selectedTab = index);
        },
        tabs: const [
          GlassTab(icon: Icon(CupertinoIcons.house), label: 'Beranda'),
          GlassTab(icon: Icon(CupertinoIcons.compass), label: 'Jelajah'),
          GlassTab(icon: Icon(CupertinoIcons.briefcase), label: 'Trip'),
          GlassTab(icon: Icon(CupertinoIcons.chart_pie), label: 'Laporan'),
          GlassTab(icon: Icon(CupertinoIcons.person), label: 'Profil'),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 52),
        child: IndexedStack(
          index: _selectedTab,
          children: [
            HomeScreen(
              onNavigateTab: (tab) => setState(() => _selectedTab = tab),
            ),
            const ExploreScreen(),
            const MyTripScreen(),
            const ReportScreen(),
            const ProfileScreen(),
          ],
        ),
      ),
    );
  }
}
