import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/payment_methods.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/topup_request_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/models/withdraw_request_model.dart';
import '../../../shared/widgets/app_modal_sheet.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/admin_provider.dart';

class AdminCommunityScreen extends StatefulWidget {
  const AdminCommunityScreen({super.key});

  @override
  State<AdminCommunityScreen> createState() => _AdminCommunityScreenState();
}

class _AdminCommunityScreenState extends State<AdminCommunityScreen> {
  final _picker = ImagePicker();
  int _tab = 0; // 0: Top-Up, 1: Mitra, 2: Cairkan, 3: Pengguna, 4: Ulasan, 5: Trip

  StatusBadge _topUpBadge(TopUpStatus status, AppPalette palette) {
    switch (status) {
      case TopUpStatus.pending:
        return StatusBadge(
          label: status.label,
          icon: CupertinoIcons.clock_fill,
          backgroundColor: palette.warningSurface,
          foregroundColor: palette.onWarningSurface,
        );
      case TopUpStatus.approved:
        return StatusBadge(
          label: status.label,
          icon: CupertinoIcons.checkmark_seal_fill,
          backgroundColor: palette.success,
          foregroundColor: palette.onSuccess,
        );
      case TopUpStatus.rejected:
        return StatusBadge(
          label: status.label,
          icon: CupertinoIcons.xmark_circle_fill,
          backgroundColor: palette.danger,
          foregroundColor: palette.onDanger,
        );
    }
  }

  StatusBadge _mitraBadge(MitraVerificationStatus status, AppPalette palette) {
    switch (status) {
      case MitraVerificationStatus.pending:
        return StatusBadge(
          label: 'Pending',
          backgroundColor: palette.warningSurface,
          foregroundColor: palette.onWarningSurface,
        );
      case MitraVerificationStatus.approved:
        return StatusBadge(
          label: 'Aktif',
          backgroundColor: palette.success,
          foregroundColor: palette.onSuccess,
        );
      case MitraVerificationStatus.rejected:
        return StatusBadge(
          label: 'Ditolak',
          backgroundColor: palette.danger,
          foregroundColor: palette.onDanger,
        );
    }
  }

  StatusBadge _withdrawBadge(WithdrawStatus status, AppPalette palette) {
    switch (status) {
      case WithdrawStatus.pending:
        return StatusBadge(
          label: status.label,
          backgroundColor: palette.warningSurface,
          foregroundColor: palette.onWarningSurface,
        );
      case WithdrawStatus.approved:
        return StatusBadge(
          label: status.label,
          backgroundColor: palette.success,
          foregroundColor: palette.onSuccess,
        );
      case WithdrawStatus.rejected:
        return StatusBadge(
          label: status.label,
          backgroundColor: palette.danger,
          foregroundColor: palette.onDanger,
        );
    }
  }

  void _openTopUpReviewSheet(TopUpRequestModel req) {
    final admin = context.read<AdminProvider>();
    final adminUid = context.read<AuthProvider>().currentUser?.uid ?? '';
    final noteCtrl = TextEditingController(text: req.adminNote ?? '');
    final proofBytes = req.decodeProofBytes();
    var processing = false;

    showAppModalSheet<void>(
      context: context,
      isFullSheet: true,
      builder: (sheetCtx) {
        final palette = AppPalette.ofContext(sheetCtx).asAdmin();
        return StatefulBuilder(
          builder: (ctx, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppModalHeader(
                title: 'Verifikasi Bukti Top-Up',
                trailing: _topUpBadge(req.status, palette),
              ),
              const SizedBox(height: AppSpace.md),
              Container(
                padding: const EdgeInsets.all(AppSpace.md),
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppFormatters.currency(req.amount),
                      style: TextStyle(
                        color: palette.accent,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Wisatawan: ${req.userName} (${req.userEmail})',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Metode: ${req.destinationAccount}',
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    if (req.senderNote.isNotEmpty)
                      Text(
                        'Catatan Pengirim: ${req.senderNote}',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                'Foto Bukti Transfer',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (proofBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  child: Image.memory(proofBytes, fit: BoxFit.contain),
                )
              else
                Text(
                  'Gambar bukti tidak tersedia.',
                  style: TextStyle(color: palette.danger),
                ),
              const SizedBox(height: AppSpace.md),
              if (req.status == TopUpStatus.pending) ...[
                GlassTextField(
                  controller: noteCtrl,
                  placeholder: 'Catatan admin (opsional ACC / alasan tolak)',
                  maxLines: 2,
                ),
                const SizedBox(height: AppSpace.md),
                Row(
                  children: [
                    Expanded(
                      child: CupertinoButton(
                        color: palette.danger,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        onPressed: processing
                            ? null
                            : () async {
                                setModalState(() => processing = true);
                                try {
                                  await admin.rejectTopUp(
                                    requestId: req.id,
                                    adminUid: adminUid,
                                    adminNote: noteCtrl.text,
                                  );
                                  if (!sheetCtx.mounted) return;
                                  Navigator.of(sheetCtx).pop();
                                } on AppException catch (e) {
                                  if (ctx.mounted) {
                                    setModalState(() => processing = false);
                                    GlassToast.show(
                                      sheetCtx,
                                      message: e.message,
                                      type: GlassToastType.error,
                                    );
                                  }
                                }
                              },
                        child: Text(
                          'Tolak',
                          style: TextStyle(
                            color: palette.onDanger,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: CupertinoButton(
                        color: palette.success,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        onPressed: processing
                            ? null
                            : () async {
                                setModalState(() => processing = true);
                                try {
                                  await admin.approveTopUp(
                                    requestId: req.id,
                                    adminUid: adminUid,
                                    adminNote: noteCtrl.text,
                                  );
                                  if (!sheetCtx.mounted) return;
                                  Navigator.of(sheetCtx).pop();
                                  if (!mounted) return;
                                  GlassToast.show(
                                    context,
                                    message: 'Top-up di-ACC! Saldo bertambah.',
                                    type: GlassToastType.success,
                                  );
                                } on AppException catch (e) {
                                  if (ctx.mounted) {
                                    setModalState(() => processing = false);
                                    GlassToast.show(
                                      sheetCtx,
                                      message: e.message,
                                      type: GlassToastType.error,
                                    );
                                  }
                                }
                              },
                        child: Text(
                          'ACC & Tambah Saldo',
                          style: TextStyle(
                            color: palette.onSuccess,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _openMitraVerificationSheet(UserModel mitra) {
    final admin = context.read<AdminProvider>();
    final noteCtrl = TextEditingController(text: mitra.mitraAdminNote ?? '');
    final proofBytes = mitra.decodeMitraProofBytes();
    var processing = false;

    showAppModalSheet<void>(
      context: context,
      isFullSheet: true,
      builder: (sheetCtx) {
        final palette = AppPalette.ofContext(sheetCtx).asAdmin();
        return StatefulBuilder(
          builder: (ctx, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppModalHeader(
                title: 'Verifikasi Akun Mitra',
                trailing: _mitraBadge(mitra.parsedMitraStatus, palette),
              ),
              const SizedBox(height: AppSpace.md),
              Container(
                padding: const EdgeInsets.all(AppSpace.md),
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mitra.mitraBusinessName ?? 'Pengelola Wisata',
                      style: TextStyle(
                        color: palette.accent,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pemilik: ${mitra.name} (${mitra.email})',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'No HP: ${mitra.phone} • Saldo: ${AppFormatters.currency(mitra.balance)}',
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                'Foto Bukti Kepemilikan / Lokasi Real Wisata',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (proofBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  child: Image.memory(proofBytes, fit: BoxFit.contain),
                )
              else
                Text(
                  'Mitra belum melampirkan foto bukti.',
                  style: TextStyle(color: palette.danger),
                ),
              const SizedBox(height: AppSpace.md),
              GlassTextField(
                controller: noteCtrl,
                placeholder: 'Catatan verifikasi Admin (opsional)',
                maxLines: 2,
              ),
              const SizedBox(height: AppSpace.md),
              Row(
                children: [
                  Expanded(
                    child: CupertinoButton(
                      color: palette.danger,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      onPressed: processing
                          ? null
                          : () async {
                              setModalState(() => processing = true);
                              await admin.verifyMitra(
                                mitraUid: mitra.uid,
                                approved: false,
                                adminNote: noteCtrl.text,
                              );
                              if (!sheetCtx.mounted) return;
                              Navigator.of(sheetCtx).pop();
                              if (!mounted) return;
                              GlassToast.show(
                                context,
                                message: 'Pengajuan akun Mitra ditolak.',
                                type: GlassToastType.info,
                              );
                            },
                      child: Text(
                        'Tolak',
                        style: TextStyle(
                          color: palette.onDanger,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: CupertinoButton(
                      color: palette.success,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      onPressed: processing
                          ? null
                          : () async {
                              setModalState(() => processing = true);
                              await admin.verifyMitra(
                                mitraUid: mitra.uid,
                                approved: true,
                                adminNote: noteCtrl.text,
                              );
                              if (!sheetCtx.mounted) return;
                              Navigator.of(sheetCtx).pop();
                              if (!mounted) return;
                              GlassToast.show(
                                context,
                                message:
                                    'Akun Mitra "${mitra.mitraBusinessName}" di-ACC & aktif!',
                                type: GlassToastType.success,
                              );
                            },
                      child: Text(
                        'ACC Akun Mitra',
                        style: TextStyle(
                          color: palette.onSuccess,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _openWithdrawReviewSheet(WithdrawRequestModel req) {
    final admin = context.read<AdminProvider>();
    final adminUid = context.read<AuthProvider>().currentUser?.uid ?? '';
    final noteCtrl = TextEditingController(text: req.adminNote ?? '');
    Uint8List? transferProof;
    var processing = false;

    showAppModalSheet<void>(
      context: context,
      isFullSheet: true,
      builder: (sheetCtx) {
        final palette = AppPalette.ofContext(sheetCtx).asAdmin();
        return StatefulBuilder(
          builder: (ctx, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppModalHeader(
                title: 'Pencairan Saldo Mitra',
                trailing: _withdrawBadge(req.status, palette),
              ),
              const SizedBox(height: AppSpace.md),
              Container(
                padding: const EdgeInsets.all(AppSpace.md),
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppFormatters.currency(req.amount),
                      style: TextStyle(
                        color: palette.accent,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Mitra: ${req.mitraName} (${req.mitraEmail})',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Tujuan: ${req.bankName} — ${req.accountNumber} (a.n. ${req.accountHolder})',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      'Diajukan: ${AppFormatters.date(req.createdAt)}',
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              if (req.status == WithdrawStatus.pending) ...[
                CupertinoButton(
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  onPressed: () async {
                    final picked = await _picker.pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 720,
                      imageQuality: 55,
                    );
                    if (picked == null) return;
                    final bytes = await picked.readAsBytes();
                    if (ctx.mounted) {
                      setModalState(() => transferProof = bytes);
                    }
                  },
                  child: Text(
                    transferProof == null
                        ? 'Lampirkan Bukti Transfer Admin (Opsional)'
                        : 'Bukti Transfer Terpilih (${(transferProof!.length / 1024).round()} KB)',
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                GlassTextField(
                  controller: noteCtrl,
                  placeholder: 'Catatan admin (opsional)',
                  maxLines: 2,
                ),
                const SizedBox(height: AppSpace.md),
                Row(
                  children: [
                    Expanded(
                      child: CupertinoButton(
                        color: palette.danger,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        onPressed: processing
                            ? null
                            : () async {
                                setModalState(() => processing = true);
                                try {
                                  await admin.rejectWithdraw(
                                    withdrawId: req.id,
                                    adminUid: adminUid,
                                    adminNote: noteCtrl.text,
                                  );
                                  if (!sheetCtx.mounted) return;
                                  Navigator.of(sheetCtx).pop();
                                  if (!mounted) return;
                                  GlassToast.show(
                                    context,
                                    message:
                                        'Pencairan ditolak & saldo dikembalikan ke Mitra.',
                                    type: GlassToastType.info,
                                  );
                                } on AppException catch (e) {
                                  if (ctx.mounted) {
                                    setModalState(() => processing = false);
                                    GlassToast.show(
                                      sheetCtx,
                                      message: e.message,
                                      type: GlassToastType.error,
                                    );
                                  }
                                }
                              },
                        child: Text(
                          'Tolak & Refund',
                          style: TextStyle(
                            color: palette.onDanger,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: CupertinoButton(
                        color: palette.success,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        onPressed: processing
                            ? null
                            : () async {
                                setModalState(() => processing = true);
                                try {
                                  await admin.approveWithdraw(
                                    withdrawId: req.id,
                                    adminUid: adminUid,
                                    adminNote: noteCtrl.text,
                                    transferProofBytes: transferProof,
                                  );
                                  if (!sheetCtx.mounted) return;
                                  Navigator.of(sheetCtx).pop();
                                  if (!mounted) return;
                                  GlassToast.show(
                                    context,
                                    message: 'Pencairan saldo Mitra di-ACC!',
                                    type: GlassToastType.success,
                                  );
                                } on AppException catch (e) {
                                  if (ctx.mounted) {
                                    setModalState(() => processing = false);
                                    GlassToast.show(
                                      sheetCtx,
                                      message: e.message,
                                      type: GlassToastType.error,
                                    );
                                  }
                                }
                              },
                        child: Text(
                          'ACC & Tandai Dicairkan',
                          style: TextStyle(
                            color: palette.onSuccess,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else if (req.decodeTransferProofBytes() != null) ...[
                Text(
                  'Bukti Transfer Admin',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  child: Image.memory(
                    req.decodeTransferProofBytes()!,
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context).asAdmin();
    final admin = context.watch<AdminProvider>();

    final tabs = [
      (
        label: admin.pendingTopUpCount > 0
            ? 'Top-Up (${admin.pendingTopUpCount})'
            : 'Top-Up',
      ),
      (
        label: admin.pendingMitraCount > 0
            ? 'ACC Mitra (${admin.pendingMitraCount})'
            : 'ACC Mitra',
      ),
      (
        label: admin.pendingWithdrawCount > 0
            ? 'Cairkan (${admin.pendingWithdrawCount})'
            : 'Cairkan',
      ),
      (label: 'Pengguna'),
      (label: 'Ulasan'),
      (label: 'Trip'),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        120,
      ),
      children: [
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (var i = 0; i < tabs.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GlassToggle.button(
                    value: _tab == i,
                    surfaceStyle: GlassSurfaceStyle.solid,
                    label: tabs[i].label,
                    activeColor: palette.accent,
                    onChanged: (_) => setState(() => _tab = i),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        if (_tab == 0)
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'VERIFIKASI TOP-UP SALDO USER (${admin.topUpRequests.length})',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: admin.topUpRequests.isEmpty
                ? [
                    GlassListTile(
                      title: Text(
                        'Belum ada pengajuan top-up.',
                        style: TextStyle(color: palette.textSecondary),
                      ),
                    ),
                  ]
                : [
                    for (final req in admin.topUpRequests)
                      GlassListTile(
                        title: Text(
                          '${req.userName} • ${AppFormatters.currency(req.amount)}',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${req.paymentMethod.label} • ${AppFormatters.date(req.createdAt)}',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        trailing: _topUpBadge(req.status, palette),
                        onTap: () => _openTopUpReviewSheet(req),
                      ),
                  ],
          )
        else if (_tab == 1)
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'VERIFIKASI AKUN MITRA WISATA (${admin.mitraUsers.length})',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: admin.mitraUsers.isEmpty
                ? [
                    GlassListTile(
                      title: Text(
                        'Belum ada pendaftar Pengelola Wisata (Mitra).',
                        style: TextStyle(color: palette.textSecondary),
                      ),
                    ),
                  ]
                : [
                    for (final m in admin.mitraUsers)
                      GlassListTile(
                        title: Text(
                          m.mitraBusinessName ?? m.name,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${m.name} • ${m.email}',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        trailing: _mitraBadge(m.parsedMitraStatus, palette),
                        onTap: () => _openMitraVerificationSheet(m),
                      ),
                  ],
          )
        else if (_tab == 2)
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'PENCAIRAN SALDO MITRA (${admin.withdrawRequests.length})',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: admin.withdrawRequests.isEmpty
                ? [
                    GlassListTile(
                      title: Text(
                        'Belum ada pengajuan pencairan saldo dari Mitra.',
                        style: TextStyle(color: palette.textSecondary),
                      ),
                    ),
                  ]
                : [
                    for (final w in admin.withdrawRequests)
                      GlassListTile(
                        title: Text(
                          '${w.mitraName} • ${AppFormatters.currency(w.amount)}',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${w.bankName} ${w.accountNumber} (${w.accountHolder})',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        trailing: _withdrawBadge(w.status, palette),
                        onTap: () => _openWithdrawReviewSheet(w),
                      ),
                  ],
          )
        else if (_tab == 3)
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'DATA PENGGUNA (${admin.users.length})',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: admin.users.isEmpty
                ? [
                    GlassListTile(
                      title: Text(
                        'Belum ada pengguna terdaftar.',
                        style: TextStyle(color: palette.textSecondary),
                      ),
                    ),
                  ]
                : [
                    for (final u in admin.users)
                      GlassListTile(
                        title: Text(
                          u.name.isEmpty ? u.email : u.name,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${u.email}\nSaldo: ${AppFormatters.currency(u.balance)}',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        trailing: StatusBadge(
                          label: u.role.toUpperCase(),
                          backgroundColor: u.isAdmin
                              ? palette.accent
                              : (u.isMitra
                                  ? palette.mitraAccent
                                  : palette.surfaceMuted),
                          foregroundColor: u.isAdmin
                              ? palette.onAccent
                              : (u.isMitra
                                  ? palette.onMitraAccent
                                  : palette.textPrimary),
                        ),
                      ),
                  ],
          )
        else if (_tab == 4)
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'MODERASI ULASAN (${admin.reviews.length})',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: admin.reviews.isEmpty
                ? [
                    GlassListTile(
                      title: Text(
                        'Belum ada ulasan.',
                        style: TextStyle(color: palette.textSecondary),
                      ),
                    ),
                  ]
                : [
                    for (final r in admin.reviews)
                      GlassListTile(
                        title: Text(
                          '${r.userName} • ★ ${r.rating.toStringAsFixed(0)}',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${r.comment}\n${AppFormatters.date(r.createdAt)}',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        trailing: CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () => admin.deleteReview(r.id),
                          child: Icon(
                            CupertinoIcons.trash,
                            size: 18,
                            color: palette.danger,
                          ),
                        ),
                      ),
                  ],
          )
        else
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'DATA PERJALANAN (${admin.trips.length})',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: admin.trips.isEmpty
                ? [
                    GlassListTile(
                      title: Text(
                        'Belum ada perjalanan.',
                        style: TextStyle(color: palette.textSecondary),
                      ),
                    ),
                  ]
                : [
                    for (final t in admin.trips)
                      GlassListTile(
                        title: Text(
                          t.tripName,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${AppFormatters.dateRange(t.startDate, t.endDate)} • ${t.status.label}',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        trailing: Text(
                          AppFormatters.compactCurrency(t.budget),
                          style: TextStyle(
                            color: palette.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
          ),
      ],
    );
  }
}
