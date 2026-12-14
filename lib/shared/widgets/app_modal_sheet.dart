import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../theme/app_theme.dart';

/// Menutup keyboard aktif secara aman dari mana saja.
void dismissKeyboard() {
  FocusManager.instance.primaryFocus?.unfocus();
}

/// Membuka [GlassModalSheet] yang otomatis naik di atas keyboard (`viewInsets`),
/// selalu scrollable tanpa overflow, mendukung geser/ketuk luar untuk menutup
/// keyboard, dan memakai permukaan solid konsisten dengan [AppPalette].
Future<T?> showAppModalSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isFullSheet = false,
  EdgeInsets? contentPadding,
}) {
  dismissKeyboard();

  return GlassModalSheet.show<T>(
    context: context,
    useRootNavigator: true,
    detents: isFullSheet
        ? const {GlassSheetDetent.large}
        : const {GlassSheetDetent.fitted},
    initialState: isFullSheet ? GlassSheetState.full : GlassSheetState.half,
    surfaceStyle: GlassSurfaceStyle.solid,
    expandedColor: AppPalette.light.surface,
    expandedDarkColor: AppPalette.dark.surface,
    suppressInteractionOnChildren: true,
    builder: (sheetCtx) {
      final keyboardInset = MediaQuery.viewInsetsOf(sheetCtx).bottom;
      final safeBottom = MediaQuery.paddingOf(sheetCtx).bottom;
      final basePadding = contentPadding ??
          EdgeInsets.fromLTRB(
            20,
            18,
            20,
            keyboardInset > 0 ? 18 : 24 + safeBottom,
          );

      return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: dismissKeyboard,
        child: Padding(
          padding: EdgeInsets.only(bottom: keyboardInset),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: basePadding,
            child: builder(sheetCtx),
          ),
        ),
      );
    },
  );
}

/// Header konsisten untuk isi modal (judul + opsional badge + tombol tutup).
class AppModalHeader extends StatelessWidget {
  const AppModalHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(
                    color: palette.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
        const SizedBox(width: 4),
        CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(32, 32),
          onPressed: () {
            dismissKeyboard();
            Navigator.of(context).pop();
          },
          child: Icon(
            CupertinoIcons.xmark_circle_fill,
            size: 24,
            color: palette.textSecondary,
          ),
        ),
      ],
    );
  }
}
