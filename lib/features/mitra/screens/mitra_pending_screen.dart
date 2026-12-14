import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';

/// Layar tunggu verifikasi untuk Mitra (Pengelola Destinasi) sebelum di-ACC Admin.
class MitraPendingScreen extends StatefulWidget {
  const MitraPendingScreen({super.key});

  @override
  State<MitraPendingScreen> createState() => _MitraPendingScreenState();
}

class _MitraPendingScreenState extends State<MitraPendingScreen> {
  final _picker = ImagePicker();
  final _businessCtrl = TextEditingController();
  Uint8List? _newProofBytes;

  @override
  void dispose() {
    _businessCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickNewProof() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 720,
      imageQuality: 55,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() => _newProofBytes = bytes);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context).asMitra();
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    if (user == null) return const SizedBox.shrink();

    final isRejected =
        user.parsedMitraStatus == MitraVerificationStatus.rejected;
    final currentProof = user.decodeMitraProofBytes();
    if (_businessCtrl.text.isEmpty && user.mitraBusinessName != null) {
      _businessCtrl.text = user.mitraBusinessName!;
    }

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      extendBody: false,
      appBar: GlassAppBar(
        title: const Text('Verifikasi Pengelola'),
        actions: [
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            onPressed: auth.signOut,
            child: Text(
              'Logout',
              style: TextStyle(
                color: palette.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(AppSpace.md),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpace.md),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(
                  label: user.parsedMitraStatus.label,
                  icon: isRejected
                      ? CupertinoIcons.xmark_octagon_fill
                      : CupertinoIcons.clock_fill,
                  backgroundColor: isRejected
                      ? palette.danger
                      : palette.warningSurface,
                  foregroundColor: isRejected
                      ? palette.onDanger
                      : palette.onWarningSurface,
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  isRejected
                      ? 'Pengajuan Pengelola Ditolak Admin'
                      : 'Akun Menunggu Verifikasi Admin',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isRejected
                      ? (user.mitraAdminNote ??
                          'Foto bukti kepemilikan belum sesuai. Silakan unggah ulang foto yang jelas.')
                      : 'Admin sedang memeriksa foto bukti kepemilikan / lokasi real untuk "${user.mitraBusinessName ?? '-'}". Setelah di-ACC, Dashboard Pengelola akan otomatis terbuka.',
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          if (currentProof != null) ...[
            const SizedBox(height: AppSpace.md),
            Text(
              'Foto Bukti yang Dikirim',
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: Image.memory(
                currentProof,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
          if (isRejected) ...[
            const SizedBox(height: AppSpace.lg),
            GlassGroupedSection(
              surfaceStyle: GlassSurfaceStyle.solid,
              header: Text(
                'KIRIM ULANG BUKTI KEPEMILIKAN',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpace.sm),
                  child: Column(
                    children: [
                      GlassTextField(
                        controller: _businessCtrl,
                        placeholder: 'Nama tempat wisata / usaha',
                      ),
                      const SizedBox(height: AppSpace.sm),
                      SizedBox(
                        width: double.infinity,
                        child: CupertinoButton(
                          color: palette.surfaceMuted,
                          borderRadius:
                              BorderRadius.circular(AppRadius.control),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          onPressed: _pickNewProof,
                          child: Text(
                            _newProofBytes == null
                                ? 'Pilih Foto Bukti Baru'
                                : 'Foto Baru Dipilih (${(_newProofBytes!.length / 1024).round()} KB)',
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpace.sm),
                      SizedBox(
                        width: double.infinity,
                        child: CupertinoButton(
                          color: palette.accent,
                          borderRadius:
                              BorderRadius.circular(AppRadius.control),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          onPressed: auth.isBusy || _newProofBytes == null
                              ? null
                              : () async {
                                  final ok = await auth.resubmitMitraProof(
                                    businessName: _businessCtrl.text,
                                    proofBytes: _newProofBytes!,
                                  );
                                  if (!context.mounted) return;
                                  GlassToast.show(
                                    context,
                                    message: ok
                                        ? 'Bukti baru terkirim! Menunggu verifikasi ulang Admin.'
                                        : (auth.errorMessage ??
                                            'Gagal mengirim ulang bukti.'),
                                    type: ok
                                        ? GlassToastType.success
                                        : GlassToastType.error,
                                  );
                                },
                          child: Text(
                            'Kirim Ulang Pengajuan',
                            style: TextStyle(
                              color: palette.onAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
