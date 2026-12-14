import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validators.dart';
import '../../../theme/app_theme.dart';
import '../providers/auth_provider.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  String? _validationError;
  bool _sent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final err = AppValidators.email(_emailController.text);
    if (err != null) {
      setState(() => _validationError = err);
      return;
    }
    setState(() => _validationError = null);

    final auth = context.read<AuthProvider>();
    final ok = await auth.sendPasswordReset(_emailController.text);
    if (!mounted) return;
    if (ok) {
      setState(() => _sent = true);
      GlassToast.show(
        context,
        message: 'Tautan reset password dikirim ke email tersebut.',
        type: GlassToastType.success,
      );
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
        title: const Text('Lupa Password'),
        leading: GlassIconButton(
          icon: Icon(CupertinoIcons.back, color: palette.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(AppSpace.md),
        children: [
          Text(
            'Reset kata sandi akun.',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Masukkan email yang terdaftar. Kami akan mengirimkan tautan pemulihan kata sandi ke emailmu.',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpace.sm),
                child: GlassTextField(
                  controller: _emailController,
                  placeholder: 'Email terdaftar',
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icon(
                    CupertinoIcons.mail,
                    size: 18,
                    color: palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          if (_validationError != null) ...[
            const SizedBox(height: AppSpace.sm),
            Text(
              _validationError!,
              style: TextStyle(color: palette.danger, fontSize: 13),
            ),
          ],
          if (_sent) ...[
            const SizedBox(height: AppSpace.sm),
            Text(
              'Periksa kotak masuk atau folder spam email kamu.',
              style: TextStyle(
                color: palette.success,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: AppSpace.lg),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              color: palette.accent,
              borderRadius: BorderRadius.circular(AppRadius.control),
              padding: const EdgeInsets.symmetric(vertical: 15),
              onPressed: auth.isBusy ? null : _submit,
              child: auth.isBusy
                  ? CupertinoActivityIndicator(color: palette.onAccent)
                  : Text(
                      'Kirim Tautan Reset',
                      style: TextStyle(
                        color: palette.onAccent,
                        fontSize: 15,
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
