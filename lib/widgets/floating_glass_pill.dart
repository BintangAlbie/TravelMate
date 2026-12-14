import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../theme/app_theme.dart';

/// Floating Liquid Glass action pill placed over scrollable content in a [Stack].
///
/// Uses [AdaptiveGlass] inside [LiquidGlassLayer] with the iOS 27 presets
/// ([LiquidGlassSettings.ios27Light] / [LiquidGlassSettings.ios27Dark]) so
/// optical refraction renders on Impeller (iOS/Android/macOS) and falls back
/// cleanly on Skia/Web/Windows.
class FloatingGlassPill extends StatelessWidget {
  const FloatingGlassPill({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.width = 220,
    this.height = 56,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final brightness = CupertinoTheme.brightnessOf(context);
    final palette = AppPalette.of(brightness);
    final settings = brightness == Brightness.dark
        ? LiquidGlassSettings.ios27Dark
        : LiquidGlassSettings.ios27Light;

    return LiquidGlassLayer(
      settings: settings,
      child: AdaptiveGlass(
        shape: const LiquidRoundedSuperellipse(
          borderRadius: AppRadius.glassPill,
        ),
        settings: settings,
        quality: GlassQuality.premium,
        isInteractive: true,
        child: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: Size(width, height),
          onPressed: onPressed,
          child: SizedBox(
            width: width,
            height: height,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 19, color: palette.textPrimary),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
