import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/config/firebase_bootstrap.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/theme_provider.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  FirebaseConnectionReport? _report;
  bool _checking = false;

  Future<void> _checkFirebase() async {
    setState(() => _checking = true);
    final res = await FirebaseBootstrap.verifyConnection();
    if (!mounted) return;
    setState(() {
      _report = res;
      _checking = false;
    });
  }

  Future<void> _confirmLogout() async {
    final auth = context.read<AuthProvider>();
    await GlassDialog.show(
      context: context,
      title: 'Logout Admin?',
      message: 'Kamu akan keluar dari Panel Administrator TravelMate.',
      actions: [
        GlassDialogAction(
          label: 'Batal',
          onPressed: () => Navigator.of(context).pop(),
        ),
        GlassDialogAction(
          label: 'Keluar',
          isDestructive: true,
          onPressed: () async {
            Navigator.of(context).pop();
            await auth.signOut();
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context).asAdmin();
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final user = auth.currentUser;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        120,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpace.md),
          decoration: BoxDecoration(
            color: palette.accent,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AKUN ADMINISTRATOR',
                style: TextStyle(
                  color: palette.onAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                user?.name ?? 'Administrator',
                style: TextStyle(
                  color: palette.onAccent,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                user?.email ?? '-',
                style: TextStyle(color: palette.onAccent, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          header: Text(
            'PENGATURAN SISTEM',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: [
            MergeSemantics(
              child: GlassListTile(
                leading: Icon(CupertinoIcons.moon, color: palette.accent),
                title: Text(
                  'Mode Gelap',
                  style: TextStyle(color: palette.textPrimary),
                ),
                trailing: GlassSwitch(
                  value: theme.isDark,
                  onChanged: theme.setDarkMode,
                  activeColor: palette.accent,
                ),
              ),
            ),
            GlassListTile(
              leading: Icon(CupertinoIcons.cloud, color: palette.accent),
              title: Text(
                _report?.summary ?? 'Cek Status Koneksi Server',
                style: TextStyle(color: palette.textPrimary),
              ),
              subtitle: _report?.details != null
                  ? Text(
                      _report!.details!,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    )
                  : null,
              trailing: _checking
                  ? const CupertinoActivityIndicator()
                  : Icon(CupertinoIcons.refresh, color: palette.accent),
              onTap: _checking ? null : _checkFirebase,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.lg),
        SizedBox(
          width: double.infinity,
          child: CupertinoButton(
            color: palette.danger,
            borderRadius: BorderRadius.circular(AppRadius.control),
            padding: const EdgeInsets.symmetric(vertical: 14),
            onPressed: _confirmLogout,
            child: Text(
              'Logout Admin',
              style: TextStyle(
                color: palette.onDanger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
