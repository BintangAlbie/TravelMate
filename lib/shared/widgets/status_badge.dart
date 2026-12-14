import 'package:flutter/cupertino.dart';

import '../../core/utils/sc3_calculator.dart';
import '../../theme/app_theme.dart';

/// Badge status beraksesibilitas tinggi (selalu menggabungkan ikon + label teks).
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;

  factory StatusBadge.budgetHealth(
    BudgetHealthStatus status,
    AppPalette palette,
  ) {
    switch (status) {
      case BudgetHealthStatus.safe:
        return StatusBadge(
          label: status.label,
          icon: CupertinoIcons.checkmark_shield_fill,
          backgroundColor: palette.success,
          foregroundColor: palette.onSuccess,
        );
      case BudgetHealthStatus.nearLimit:
        return StatusBadge(
          label: status.label,
          icon: CupertinoIcons.exclamationmark_circle_fill,
          backgroundColor: palette.warningSurface,
          foregroundColor: palette.onWarningSurface,
        );
      case BudgetHealthStatus.overBudget:
        return StatusBadge(
          label: status.label,
          icon: CupertinoIcons.xmark_octagon_fill,
          backgroundColor: palette.danger,
          foregroundColor: palette.onDanger,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foregroundColor),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: foregroundColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
