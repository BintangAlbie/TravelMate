import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_modal_sheet.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/theme_provider.dart';
import '../../destination/screens/destination_detail_screen.dart';
import '../../explore/providers/destination_provider.dart';
import '../../wallet/screens/my_bookings_screen.dart';
import '../../wallet/screens/wallet_topup_screen.dart';
import '../../weather/screens/weather_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _picker = ImagePicker();

  Future<void> _pickAndUploadAvatar() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 420,
        imageQuality: 60,
      );
      if (picked == null || !mounted) return;
      final auth = context.read<AuthProvider>();
      final ok = await auth.uploadAvatar(File(picked.path));
      if (!mounted) return;
      GlassToast.show(
        context,
        message: ok
            ? 'Foto profil berhasil diperbarui.'
            : (auth.errorMessage ?? 'Gagal mengunggah foto profil.'),
        type: ok ? GlassToastType.success : GlassToastType.error,
      );
    } catch (_) {
      if (!mounted) return;
      GlassToast.show(
        context,
        message: 'Tidak dapat membuka galeri foto.',
        type: GlassToastType.error,
      );
    }
  }

  void _openEditProfileSheet() {
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user == null) return;

    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phone);

    showAppModalSheet<void>(
      context: context,
      builder: (sheetCtx) {
        final palette = AppPalette.ofContext(sheetCtx);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppModalHeader(title: 'Edit Profil'),
            const SizedBox(height: AppSpace.sm),
            GlassTextField(controller: nameCtrl, placeholder: 'Nama lengkap'),
            const SizedBox(height: AppSpace.sm),
            GlassTextField(
              controller: phoneCtrl,
              placeholder: 'Nomor telepon',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: AppSpace.md),
            SizedBox(
              width: double.infinity,
              child: CupertinoButton(
                color: palette.accent,
                borderRadius: BorderRadius.circular(AppRadius.control),
                padding: const EdgeInsets.symmetric(vertical: 13),
                onPressed: () async {
                  dismissKeyboard();
                  final err =
                      AppValidators.requiredText(nameCtrl.text, 'Nama');
                  if (err != null) {
                    GlassToast.show(
                      sheetCtx,
                      message: err,
                      type: GlassToastType.warning,
                    );
                    return;
                  }
                  final ok = await auth.updateProfile(
                    name: nameCtrl.text,
                    phone: phoneCtrl.text,
                  );
                  if (!sheetCtx.mounted) return;
                  if (ok) Navigator.of(sheetCtx).pop();
                },
                child: Text(
                  'Simpan Perubahan',
                  style: TextStyle(
                    color: palette.onAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmLogout() async {
    final auth = context.read<AuthProvider>();
    await GlassDialog.show(
      context: context,
      title: 'Keluar dari TravelMate?',
      message: 'Kamu perlu login kembali untuk mengakses rencana perjalananmu.',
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

  Widget _buildAvatarImage(String? photoUrl, AppPalette palette) {
    if (photoUrl == null || photoUrl.isEmpty) {
      return _AvatarFallback(palette: palette);
    }
    if (photoUrl.startsWith('data:image/')) {
      final commaIdx = photoUrl.indexOf(',');
      if (commaIdx != -1) {
        try {
          final bytes = base64Decode(photoUrl.substring(commaIdx + 1));
          return Image.memory(
            bytes,
            width: 60,
            height: 60,
            fit: BoxFit.cover,
          );
        } catch (_) {
          return _AvatarFallback(palette: palette);
        }
      }
    }
    return Image.network(
      photoUrl,
      width: 60,
      height: 60,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _AvatarFallback(palette: palette),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final favorites = context.watch<DestinationProvider>().favoriteDestinations;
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
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: palette.border),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: _pickAndUploadAvatar,
                child: ClipOval(
                  child: _buildAvatarImage(user?.photoUrl, palette),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.name ?? 'Wisatawan',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      user?.email ?? '-',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.textSecondary, fontSize: 13),
                    ),
                    Text(
                      user?.phone.isNotEmpty == true
                          ? user!.phone
                          : 'Belum ada nomor HP',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.accent, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          header: Text(
            'AKUN & PREFERENSI',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: [
            GlassListTile(
              leading: Icon(
                CupertinoIcons.creditcard_fill,
                color: palette.accent,
              ),
              title: Text(
                'Saldo & Top-Up',
                style: TextStyle(color: palette.textPrimary),
              ),
              subtitle: Text(
                'Saldo aktif: ${AppFormatters.currency(user?.balance ?? 0)}',
                style: TextStyle(
                  color: palette.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              trailing: GlassListTile.chevron,
              onTap: () {
                Navigator.of(context).push(
                  CupertinoPageRoute<void>(
                    builder: (_) => const WalletTopUpScreen(),
                  ),
                );
              },
            ),
            GlassListTile(
              leading: Icon(
                CupertinoIcons.ticket_fill,
                color: palette.accent,
              ),
              title: Text(
                'Tiket & Daftar Online Saya',
                style: TextStyle(color: palette.textPrimary),
              ),
              trailing: GlassListTile.chevron,
              onTap: () {
                Navigator.of(context).push(
                  CupertinoPageRoute<void>(
                    builder: (_) => const MyBookingsScreen(),
                  ),
                );
              },
            ),
            GlassListTile(
              leading: Icon(CupertinoIcons.pencil, color: palette.accent),
              title: Text('Edit Profil', style: TextStyle(color: palette.textPrimary)),
              trailing: GlassListTile.chevron,
              onTap: _openEditProfileSheet,
            ),
            GlassListTile(
              leading: Icon(CupertinoIcons.camera, color: palette.accent),
              title: Text(
                'Ubah Foto Profil',
                style: TextStyle(color: palette.textPrimary),
              ),
              trailing: GlassListTile.chevron,
              onTap: _pickAndUploadAvatar,
            ),
            GlassListTile(
              leading: Icon(CupertinoIcons.cloud_sun, color: palette.accent),
              title: Text(
                'Prakiraan Cuaca',
                style: TextStyle(color: palette.textPrimary),
              ),
              trailing: GlassListTile.chevron,
              onTap: () {
                Navigator.of(context).push(
                  CupertinoPageRoute<void>(
                    builder: (_) => const WeatherScreen(),
                  ),
                );
              },
            ),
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
          ],
        ),
        const SizedBox(height: AppSpace.md),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          header: Text(
            'DESTINASI FAVORIT (${favorites.length})',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: favorites.isEmpty
              ? [
                  GlassListTile(
                    title: Text(
                      'Belum ada destinasi favorit.',
                      style: TextStyle(color: palette.textSecondary),
                    ),
                  ),
                ]
              : [
                  for (final fav in favorites)
                    GlassListTile(
                      leading: Icon(
                        CupertinoIcons.heart_fill,
                        color: palette.danger,
                        size: 18,
                      ),
                      title: Text(
                        fav.name,
                        style: TextStyle(color: palette.textPrimary),
                      ),
                      subtitle: Text(
                        fav.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: GlassListTile.chevron,
                      onTap: () {
                        Navigator.of(context).push(
                          CupertinoPageRoute<void>(
                            builder: (_) =>
                                DestinationDetailScreen(destination: fav),
                          ),
                        );
                      },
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
              'Logout',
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

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback({required this.palette});

  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      color: palette.surfaceMuted,
      alignment: Alignment.center,
      child: Icon(
        CupertinoIcons.person_fill,
        size: 28,
        color: palette.accent,
      ),
    );
  }
}
