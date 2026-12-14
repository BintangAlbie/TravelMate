import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/app_modal_sheet.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/theme_provider.dart';
import '../providers/admin_provider.dart';
import 'admin_catalog_screen.dart';
import 'admin_community_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_settings_screen.dart';

/// Navigasi Admin Mobile (4 tab Liquid Glass dengan tema Teal terpadu + badge ADMIN).
class AdminBottomShell extends StatefulWidget {
  const AdminBottomShell({super.key});

  @override
  State<AdminBottomShell> createState() => _AdminBottomShellState();
}

class _AdminBottomShellState extends State<AdminBottomShell> {
  int _selectedTab = 0;

  static const _titles = ['Ringkasan', 'Katalog', 'Komunitas', 'Sistem'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminProvider>().bindAdmin(true);
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context).asAdmin();
    final theme = context.watch<ThemeProvider>();

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      resizeToAvoidBottomInset: false,
      appBar: GlassAppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StatusBadge(
              label: 'ADMIN',
              backgroundColor: palette.accent,
              foregroundColor: palette.onAccent,
            ),
            const SizedBox(width: 8),
            Text(
              _titles[_selectedTab],
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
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
          GlassTab(icon: Icon(CupertinoIcons.chart_bar), label: 'Ringkasan'),
          GlassTab(icon: Icon(CupertinoIcons.layers), label: 'Katalog'),
          GlassTab(icon: Icon(CupertinoIcons.person_3), label: 'Komunitas'),
          GlassTab(icon: Icon(CupertinoIcons.gear), label: 'Sistem'),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 52),
        child: IndexedStack(
          index: _selectedTab,
          children: const [
            AdminDashboardScreen(),
            AdminCatalogScreen(),
            AdminCommunityScreen(),
            AdminSettingsScreen(),
          ],
        ),
      ),
    );
  }
}
