import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/payment_methods.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/topup_request_model.dart';
import '../../../data/services/topup_service.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';

class WalletTopUpScreen extends StatefulWidget {
  const WalletTopUpScreen({super.key});

  @override
  State<WalletTopUpScreen> createState() => _WalletTopUpScreenState();
}

class _WalletTopUpScreenState extends State<WalletTopUpScreen> {
  final _topUpService = TopUpService();
  final _picker = ImagePicker();
  final _amountController = TextEditingController(text: '100000');
  final _noteController = TextEditingController();

  TopUpPaymentMethod _selectedMethod = TopUpPaymentMethod.qris;
  Uint8List? _proofBytes;
  bool _submitting = false;

  static const _quickAmounts = [50000, 100000, 250000, 500000];

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickProof(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 720,
        imageQuality: 55,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.length > TopUpService.maxProofBytes) {
        GlassToast.show(
          context,
          message:
              'Ukuran foto terlalu besar (${(bytes.length / 1024).round()} KB). Pilih foto lebih kecil.',
          type: GlassToastType.warning,
        );
        return;
      }
      setState(() => _proofBytes = bytes);
    } catch (_) {
      if (!mounted) return;
      GlassToast.show(
        context,
        message: 'Tidak dapat membuka kamera atau galeri.',
        type: GlassToastType.error,
      );
    }
  }

  Future<void> _copyAccountNumber() async {
    await Clipboard.setData(ClipboardData(text: _selectedMethod.accountNumber));
    if (!mounted) return;
    GlassToast.show(
      context,
      message: '${_selectedMethod.isQris ? 'NMID QRIS' : 'Nomor rekening'} disalin.',
      type: GlassToastType.success,
    );
  }

  Future<void> _submitTopUp() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    final amount = double.tryParse(
      _amountController.text.replaceAll('.', '').replaceAll(',', '').trim(),
    );
    if (amount == null || amount < TopUpService.minTopUpAmount) {
      GlassToast.show(
        context,
        message: 'Masukkan nominal top-up minimal Rp 10.000.',
        type: GlassToastType.warning,
      );
      return;
    }
    if (_proofBytes == null || _proofBytes!.isEmpty) {
      GlassToast.show(
        context,
        message: 'Lampirkan foto bukti transfer / pembayaran terlebih dahulu.',
        type: GlassToastType.warning,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await _topUpService.submitTopUpRequest(
        userId: user.uid,
        userName: user.name.isEmpty ? user.email : user.name,
        userEmail: user.email,
        amount: amount,
        paymentMethod: _selectedMethod,
        proofBytes: _proofBytes!,
        senderNote: _noteController.text,
      );
      if (!mounted) return;
      setState(() {
        _proofBytes = null;
        _noteController.clear();
      });
      GlassToast.show(
        context,
        message:
            'Pengajuan top-up terkirim! Menunggu verifikasi dan ACC dari Admin.',
        type: GlassToastType.success,
      );
    } on AppException catch (e) {
      if (!mounted) return;
      GlassToast.show(context, message: e.message, type: GlassToastType.error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  StatusBadge _statusBadge(TopUpStatus status, AppPalette palette) {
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

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final user = context.watch<AuthProvider>().currentUser;

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      extendBody: false,
      appBar: GlassAppBar(
        title: const Text('Saldo & Top-Up'),
        leading: GlassIconButton(
          icon: Icon(CupertinoIcons.back, color: palette.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(
          AppSpace.md,
          AppSpace.sm,
          AppSpace.md,
          AppSpace.xl,
        ),
        children: [
          // Kartu Saldo Aktif
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: palette.accent,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SALDO TRAVELMATE AKTIF',
                  style: TextStyle(
                    color: palette.onAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppFormatters.currency(user?.balance ?? 0),
                  style: TextStyle(
                    color: palette.onAccent,
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Top-up otomatis masuk ke saldo setelah bukti transfer dicek dan di-ACC oleh Admin.',
                  style: TextStyle(
                    color: palette.onAccent,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          // Langkah 1: Nominal Top-Up
          Text(
            '1. Pilih Nominal Top-Up',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final nominal in _quickAmounts)
                GlassToggle.button(
                  value: _amountController.text.trim() == '$nominal',
                  surfaceStyle: GlassSurfaceStyle.solid,
                  label: AppFormatters.currency(nominal),
                  activeColor: palette.accent,
                  onChanged: (_) =>
                      setState(() => _amountController.text = '$nominal'),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          GlassTextField(
            controller: _amountController,
            surfaceStyle: GlassSurfaceStyle.solid,
            placeholder: 'Nominal lainnya (minimal Rp 10.000)',
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpace.lg),
          // Langkah 2: Pilih QRIS atau Nomor Rekening
          Text(
            '2. Pilih Metode Pembayaran (QRIS / Rekening)',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final method in TopUpPaymentMethod.values)
                GlassToggle.button(
                  value: _selectedMethod == method,
                  surfaceStyle: GlassSurfaceStyle.solid,
                  label: method.label,
                  activeColor: palette.accent,
                  onChanged: (_) => setState(() => _selectedMethod = method),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          // Detail Rekening atau Kartu QRIS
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
                Text(
                  _selectedMethod.accountTitle,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'a.n. ${_selectedMethod.accountHolder}',
                  style: TextStyle(color: palette.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 12),
                if (_selectedMethod.isQris) ...[
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: CupertinoColors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: palette.border),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'QRIS TRAVELMATE',
                            style: TextStyle(
                              color: Color(0xFF14171A),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const SizedBox(
                            width: 150,
                            height: 150,
                            child: CustomPaint(painter: _QrisMatrixPainter()),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'NMID: ${_selectedMethod.accountNumber}',
                            style: const TextStyle(
                              color: Color(0xFF525B66),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ] else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _selectedMethod.accountNumber,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(8),
                          onPressed: _copyAccountNumber,
                          child: Text(
                            'Salin',
                            style: TextStyle(
                              color: palette.onAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_selectedMethod.isQris)
                  Center(
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      onPressed: _copyAccountNumber,
                      child: Text(
                        'Salin NMID QRIS',
                        style: TextStyle(
                          color: palette.accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          // Langkah 3: Unggah Bukti Transfer
          Text(
            '3. Kirim Bukti Transfer',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: CupertinoButton(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  onPressed: () => _pickProof(ImageSource.gallery),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        CupertinoIcons.photo,
                        size: 18,
                        color: palette.accent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Dari Galeri',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CupertinoButton(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  onPressed: () => _pickProof(ImageSource.camera),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        CupertinoIcons.camera,
                        size: 18,
                        color: palette.accent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Kamera',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_proofBytes != null) ...[
            const SizedBox(height: AppSpace.sm),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: palette.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(
                      _proofBytes!,
                      height: 190,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        'Bukti siap dikirim (${(_proofBytes!.length / 1024).round()} KB)',
                        style: TextStyle(
                          color: palette.success,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(28, 28),
                        onPressed: () => setState(() => _proofBytes = null),
                        child: Text(
                          'Hapus',
                          style: TextStyle(
                            color: palette.danger,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpace.sm),
          GlassTextField(
            controller: _noteController,
            surfaceStyle: GlassSurfaceStyle.solid,
            placeholder: 'Catatan pengirim (opsional, mis. a.n. Bintang)',
          ),
          const SizedBox(height: AppSpace.md),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              color: palette.accent,
              borderRadius: BorderRadius.circular(AppRadius.control),
              padding: const EdgeInsets.symmetric(vertical: 15),
              onPressed: _submitting ? null : _submitTopUp,
              child: _submitting
                  ? CupertinoActivityIndicator(color: palette.onAccent)
                  : Text(
                      'Kirim Pengajuan Top-Up',
                      style: TextStyle(
                        color: palette.onAccent,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          // Riwayat Pengajuan Top-Up
          if (user != null)
            StreamBuilder<List<TopUpRequestModel>>(
              stream: _topUpService.watchUserRequests(user.uid),
              builder: (context, snapshot) {
                final items = snapshot.data ?? const [];
                return GlassGroupedSection(
                  surfaceStyle: GlassSurfaceStyle.solid,
                  header: Text(
                    'RIWAYAT TOP-UP SAYA (${items.length})',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  children: items.isEmpty
                      ? [
                          GlassListTile(
                            title: Text(
                              'Belum ada riwayat top-up.',
                              style: TextStyle(color: palette.textSecondary),
                            ),
                          ),
                        ]
                      : [
                          for (final req in items)
                            GlassListTile(
                              title: Text(
                                '${AppFormatters.currency(req.amount)} • ${req.paymentMethod.label}',
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${AppFormatters.date(req.createdAt)}'
                                '${req.adminNote != null && req.adminNote!.isNotEmpty ? '\nCatatan Admin: ${req.adminNote}' : ''}',
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              trailing: _statusBadge(req.status, palette),
                            ),
                        ],
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Menggambar pola QRIS deterministik bergaya standar QR (21x21) tanpa package tambahan.
class _QrisMatrixPainter extends CustomPainter {
  const _QrisMatrixPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 21;
    final cell = size.width / grid;
    final paint = Paint()..color = const Color(0xFF14171A);

    bool isFinder(int r, int c, int top, int left) {
      final dr = r - top;
      final dc = c - left;
      if (dr < 0 || dr > 6 || dc < 0 || dc > 6) return false;
      if (dr == 0 || dr == 6 || dc == 0 || dc == 6) return true;
      if (dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4) return true;
      return false;
    }

    bool inFinderZone(int r, int c) {
      return (r < 8 && c < 8) ||
          (r < 8 && c >= grid - 8) ||
          (r >= grid - 8 && c < 8);
    }

    for (var r = 0; r < grid; r++) {
      for (var c = 0; c < grid; c++) {
        final filled = isFinder(r, c, 0, 0) ||
            isFinder(r, c, 0, grid - 7) ||
            isFinder(r, c, grid - 7, 0) ||
            (!inFinderZone(r, c) && ((r * 7 + c * 13 + r * c) % 3 == 0));
        if (filled) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell + 0.3, cell + 0.3),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
