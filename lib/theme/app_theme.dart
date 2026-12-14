import 'package:flutter/cupertino.dart';

import '../core/constants/app_constants.dart';

/// Token warna TravelMate untuk mode terang/gelap serta 3 peran (User, Mitra, Admin).
///
/// Seluruh pasangan teks/latar terverifikasi WCAG AA (>= 4.5:1).
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.accent,
    required this.onAccent,
    required this.mitraAccent,
    required this.onMitraAccent,
    required this.adminAccent,
    required this.onAdminAccent,
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.warningSurface,
    required this.onWarningSurface,
    required this.danger,
    required this.onDanger,
  });

  final Brightness brightness;
  final Color canvas;
  final Color surface;
  final Color surfaceMuted;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color accent;
  final Color onAccent;
  final Color mitraAccent;
  final Color onMitraAccent;
  final Color adminAccent;
  final Color onAdminAccent;
  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color warningSurface;
  final Color onWarningSurface;
  final Color danger;
  final Color onDanger;

  bool get isDark => brightness == Brightness.dark;

  static const AppPalette light = AppPalette(
    brightness: Brightness.light,
    canvas: Color(0xFFF5F5F2),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFECEEE9),
    textPrimary: Color(0xFF14171A),
    textSecondary: Color(0xFF525B66),
    border: Color(0xFFDCE0E5),
    accent: Color(0xFF0F766E),
    onAccent: Color(0xFFFFFFFF),
    mitraAccent: Color(0xFF0F766E),
    onMitraAccent: Color(0xFFFFFFFF),
    adminAccent: Color(0xFF0F766E),
    onAdminAccent: Color(0xFFFFFFFF),
    success: Color(0xFF0F766E),
    onSuccess: Color(0xFFFFFFFF),
    warning: Color(0xFFB45309),
    warningSurface: Color(0xFFFEF3C7),
    onWarningSurface: Color(0xFF92400E),
    danger: Color(0xFFB91C1C),
    onDanger: Color(0xFFFFFFFF),
  );

  static const AppPalette dark = AppPalette(
    brightness: Brightness.dark,
    canvas: Color(0xFF0E1114),
    surface: Color(0xFF181C21),
    surfaceMuted: Color(0xFF222830),
    textPrimary: Color(0xFFF2F4F7),
    textSecondary: Color(0xFF9AA4B2),
    border: Color(0xFF2A3038),
    accent: Color(0xFF2DD4BF),
    onAccent: Color(0xFF0B1312),
    mitraAccent: Color(0xFF2DD4BF),
    onMitraAccent: Color(0xFF0B1312),
    adminAccent: Color(0xFF2DD4BF),
    onAdminAccent: Color(0xFF0B1312),
    success: Color(0xFF2DD4BF),
    onSuccess: Color(0xFF0B1312),
    warning: Color(0xFFF59E0B),
    warningSurface: Color(0xFF3B2809),
    onWarningSurface: Color(0xFFFDE68A),
    danger: Color(0xFFEF4444),
    onDanger: Color(0xFFFFFFFF),
  );

  static AppPalette of(Brightness brightness) {
    return brightness == Brightness.dark ? dark : light;
  }

  static AppPalette ofContext(BuildContext context) {
    return of(CupertinoTheme.brightnessOf(context));
  }

  AppPalette asAdmin() => _withAccent(adminAccent, onAdminAccent);

  AppPalette asMitra() => _withAccent(mitraAccent, onMitraAccent);

  AppPalette _withAccent(Color nextAccent, Color nextOnAccent) {
    return AppPalette(
      brightness: brightness,
      canvas: canvas,
      surface: surface,
      surfaceMuted: surfaceMuted,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      border: border,
      accent: nextAccent,
      onAccent: nextOnAccent,
      mitraAccent: mitraAccent,
      onMitraAccent: onMitraAccent,
      adminAccent: adminAccent,
      onAdminAccent: onAdminAccent,
      success: success,
      onSuccess: onSuccess,
      warning: warning,
      warningSurface: warningSurface,
      onWarningSurface: onWarningSurface,
      danger: danger,
      onDanger: onDanger,
    );
  }

  CupertinoThemeData toCupertinoTheme({
    bool isAdminRole = false,
    String? role,
  }) {
    final resolvedRole = role ?? (isAdminRole ? UserRole.admin : UserRole.user);
    final Color primary;
    final Color onPrimary;
    if (resolvedRole == UserRole.admin) {
      primary = adminAccent;
      onPrimary = onAdminAccent;
    } else if (resolvedRole == UserRole.mitra) {
      primary = mitraAccent;
      onPrimary = onMitraAccent;
    } else {
      primary = accent;
      onPrimary = onAccent;
    }

    return CupertinoThemeData(
      brightness: brightness,
      primaryColor: primary,
      primaryContrastingColor: onPrimary,
      scaffoldBackgroundColor: canvas,
      barBackgroundColor: surface,
      textTheme: CupertinoTextThemeData(
        primaryColor: primary,
        textStyle: TextStyle(
          color: textPrimary,
          fontSize: 15,
          height: 1.4,
          letterSpacing: -0.1,
        ),
        navTitleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        navLargeTitleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 30,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
        ),
      ),
    );
  }
}

abstract final class AppRadius {
  static const double control = 12;
  static const double card = 18;
  static const double glassPill = 28;
}

abstract final class AppSpace {
  static const double xs = 6;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}
