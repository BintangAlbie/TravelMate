import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/config/firebase_bootstrap.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_modal_sheet.dart';
import '../../../theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _validationError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    dismissKeyboard();
    final emailErr = AppValidators.email(_emailController.text);
    final passErr = AppValidators.password(_passwordController.text);
    if (emailErr != null || passErr != null) {
      setState(() => _validationError = emailErr ?? passErr);
      return;
    }
    setState(() => _validationError = null);

    final auth = context.read<AuthProvider>();
    final ok = await auth.signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (!ok && auth.errorMessage != null) {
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
    final themeProvider = context.watch<ThemeProvider>();

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      extendBody: false,
      appBar: GlassAppBar(
        title: const Text('Masuk'),
        actions: [
          GlassIconButton(
            icon: Icon(
              themeProvider.isDark
                  ? CupertinoIcons.sun_max
                  : CupertinoIcons.moon,
              size: 19,
              color: palette.textPrimary,
            ),
            onPressed: themeProvider.toggleTheme,
          ),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: dismissKeyboard,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            AppSpace.md,
            AppSpace.sm,
            AppSpace.md,
            AppSpace.xl,
          ),
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: Image.asset(
                  'assets/icon/app_icon.png',
                  width: 36,
                  height: 36,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 36,
                    height: 36,
                    color: palette.accent,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'TRAVELMATE',
                style: TextStyle(
                  color: palette.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            'Masuk untuk melanjutkan rencana perjalananmu.',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              height: 1.2,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            'Kelola rencana wisata, pesan tiket online, dan pantau anggaran liburanmu dalam satu aplikasi.',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          if (!FirebaseBootstrap.isInitialized) ...[
            const SizedBox(height: AppSpace.md),
            Container(
              padding: const EdgeInsets.all(AppSpace.sm),
              decoration: BoxDecoration(
                color: palette.warningSurface,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    CupertinoIcons.exclamationmark_circle_fill,
                    size: 18,
                    color: palette.onWarningSurface,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Layanan server sedang tidak tersedia. Periksa koneksi atau coba beberapa saat lagi.',
                      style: TextStyle(
                        color: palette.onWarningSurface,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpace.md),
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'KREDENSIAL AKUN',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpace.sm),
                child: Column(
                  children: [
                    GlassTextField(
                      controller: _emailController,
                      placeholder: 'Email (contoh: nama@email.com)',
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      prefixIcon: Icon(
                        CupertinoIcons.mail,
                        size: 18,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    GlassPasswordField(
                      controller: _passwordController,
                      placeholder: 'Password',
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_validationError != null || auth.errorMessage != null) ...[
            const SizedBox(height: AppSpace.sm),
            Text(
              _validationError ?? auth.errorMessage!,
              style: TextStyle(
                color: palette.danger,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(vertical: 8),
              onPressed: () {
                Navigator.of(context).push(
                  CupertinoPageRoute<void>(
                    builder: (_) => const ForgotPasswordScreen(),
                  ),
                );
              },
              child: Text(
                'Lupa password?',
                style: TextStyle(
                  color: palette.accent,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.xs),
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
                      'Masuk',
                      style: TextStyle(
                        color: palette.onAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Belum punya akun?',
                style: TextStyle(color: palette.textSecondary, fontSize: 14),
              ),
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                onPressed: () {
                  Navigator.of(context).push(
                    CupertinoPageRoute<void>(
                      builder: (_) => const RegisterScreen(),
                    ),
                  );
                },
                child: Text(
                  'Daftar',
                  style: TextStyle(
                    color: palette.accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}
