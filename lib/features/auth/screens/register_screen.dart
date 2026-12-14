import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_modal_sheet.dart';
import '../../../theme/app_theme.dart';
import '../providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _picker = ImagePicker();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _businessNameController = TextEditingController();

  int _roleTab = 0; // 0 = Wisatawan (user), 1 = Pengelola Wisata (mitra)
  Uint8List? _proofBytes;
  String? _validationError;

  bool get _isMitra => _roleTab == 1;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _businessNameController.dispose();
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
      if (bytes.length > 550 * 1024) {
        GlassToast.show(
          context,
          message:
              'Ukuran foto terlalu besar (${(bytes.length / 1024).round()} KB). Pilih gambar lebih kecil.',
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

  Future<void> _submit() async {
    dismissKeyboard();
    final nameErr = AppValidators.requiredText(_nameController.text, 'Nama');
    final emailErr = AppValidators.email(_emailController.text);
    final phoneErr =
        AppValidators.requiredText(_phoneController.text, 'Nomor telepon');
    final passErr = AppValidators.password(_passwordController.text);
    final confirmErr = _passwordController.text != _confirmPasswordController.text
        ? 'Konfirmasi password tidak cocok.'
        : null;
    final businessErr = _isMitra
        ? AppValidators.requiredText(
            _businessNameController.text,
            'Nama tempat wisata / usaha',
          )
        : null;
    final proofErr = _isMitra && (_proofBytes == null || _proofBytes!.isEmpty)
        ? 'Wajib unggah foto bukti kepemilikan / foto real lokasi wisata.'
        : null;

    final firstError = nameErr ??
        emailErr ??
        phoneErr ??
        passErr ??
        confirmErr ??
        businessErr ??
        proofErr;
    if (firstError != null) {
      setState(() => _validationError = firstError);
      return;
    }
    setState(() => _validationError = null);

    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      name: _nameController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      password: _passwordController.text,
      registerAsMitra: _isMitra,
      mitraBusinessName: _isMitra ? _businessNameController.text : null,
      mitraProofBytes: _isMitra ? _proofBytes : null,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else if (auth.errorMessage != null) {
      GlassToast.show(
        context,
        message: auth.errorMessage!,
        type: GlassToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final auth = context.watch<AuthProvider>();

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      extendBody: false,
      appBar: GlassAppBar(
        title: const Text('Daftar Akun'),
        leading: GlassIconButton(
          icon: Icon(CupertinoIcons.back, color: palette.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(
          AppSpace.md,
          AppSpace.md,
          AppSpace.md,
          AppSpace.xl,
        ),
        children: [
          Text(
            _isMitra ? 'Daftar Pengelola Destinasi' : 'Buat Akun Wisatawan',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _isMitra
                ? 'Akun Pengelola (Mitra) wajib melampirkan foto bukti lokasi/kepemilikan tempat wisata dan diverifikasi Admin sebelum aktif.'
                : 'Pilih jenis akun: Wisatawan untuk merencanakan liburan, atau Pengelola Wisata untuk mendaftarkan destinasi.',
            style: TextStyle(color: palette.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: AppSpace.md),
          GlassSegmentedControl(
            segments: const [
              GlassSegment(label: 'Wisatawan'),
              GlassSegment(label: 'Pengelola Wisata'),
            ],
            selectedIndex: _roleTab,
            onSegmentSelected: (i) => setState(() => _roleTab = i),
          ),
          const SizedBox(height: AppSpace.md),
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'DATA PENGGUNA',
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
                      controller: _nameController,
                      placeholder: 'Nama lengkap',
                      textInputAction: TextInputAction.next,
                      prefixIcon: Icon(
                        CupertinoIcons.person,
                        size: 18,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    GlassTextField(
                      controller: _emailController,
                      placeholder: 'Email aktif',
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      prefixIcon: Icon(
                        CupertinoIcons.mail,
                        size: 18,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    GlassTextField(
                      controller: _phoneController,
                      placeholder: 'Nomor HP (contoh: 08123456789)',
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      prefixIcon: Icon(
                        CupertinoIcons.phone,
                        size: 18,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    GlassPasswordField(
                      controller: _passwordController,
                      placeholder: 'Password (min. 6 karakter)',
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppSpace.sm),
                    GlassPasswordField(
                      controller: _confirmPasswordController,
                      placeholder: 'Ulangi password',
                      textInputAction: _isMitra
                          ? TextInputAction.next
                          : TextInputAction.done,
                      onSubmitted: _isMitra ? null : (_) => _submit(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_isMitra) ...[
            const SizedBox(height: AppSpace.md),
            GlassGroupedSection(
              surfaceStyle: GlassSurfaceStyle.solid,
              header: Text(
                'VERIFIKASI KEPEMILIKAN TEMPAT WISATA (WAJIB)',
                style: TextStyle(
                  color: palette.mitraAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpace.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GlassTextField(
                        controller: _businessNameController,
                        placeholder:
                            'Nama tempat wisata / curug (mis. Curug Cikaso)',
                      ),
                      const SizedBox(height: AppSpace.sm),
                      Text(
                        'Unggah foto bukti kepemilikan / surat izin / foto real lokasi wisata untuk dicek Admin:',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: CupertinoButton(
                              color: palette.surfaceMuted,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.control),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              onPressed: () => _pickProof(ImageSource.gallery),
                              child: Text(
                                'Pilih Galeri',
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: CupertinoButton(
                              color: palette.surfaceMuted,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.control),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              onPressed: () => _pickProof(ImageSource.camera),
                              child: Text(
                                'Foto Kamera',
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_proofBytes != null) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(
                            _proofBytes!,
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Foto bukti siap dikirim (${(_proofBytes!.length / 1024).round()} KB)',
                          style: TextStyle(
                            color: palette.success,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
          if (_validationError != null) ...[
            const SizedBox(height: AppSpace.sm),
            Text(
              _validationError!,
              style: TextStyle(
                color: palette.danger,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: AppSpace.lg),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              color: _isMitra ? palette.mitraAccent : palette.accent,
              borderRadius: BorderRadius.circular(AppRadius.control),
              padding: const EdgeInsets.symmetric(vertical: 15),
              onPressed: auth.isBusy ? null : _submit,
              child: auth.isBusy
                  ? CupertinoActivityIndicator(
                      color:
                          _isMitra ? palette.onMitraAccent : palette.onAccent,
                    )
                  : Text(
                      _isMitra
                          ? 'Ajukan Akun Pengelola Wisata'
                          : 'Buat Akun Wisatawan',
                      style: TextStyle(
                        color:
                            _isMitra ? palette.onMitraAccent : palette.onAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
