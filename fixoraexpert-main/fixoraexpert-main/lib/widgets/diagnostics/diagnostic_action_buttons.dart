import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';

class DiagnosticActionButtons extends StatelessWidget {
  final String leftLabel;
  final IconData leftIcon;
  final VoidCallback onLeftTap;
  final String rightLabel;
  final IconData rightIcon;
  final String? rightSubtitle;
  final VoidCallback onRightTap;

  const DiagnosticActionButtons({
    super.key,
    required this.leftLabel,
    required this.leftIcon,
    required this.onLeftTap,
    required this.rightLabel,
    required this.rightIcon,
    this.rightSubtitle,
    required this.onRightTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = colors.isDark;

    return Row(
      children: [
        // Left Button
        Expanded(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onLeftTap,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: colors.cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? colors.border.withOpacity(0.6)
                        : const Color(0xFFCBD5E1),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      leftIcon,
                      size: 16,
                      color:
                          isDark ? colors.copperGold : const Color(0xFFC77A3B),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      leftLabel,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Right Button
        Expanded(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onRightTap,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: isDark ? colors.cardBg : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? colors.border.withOpacity(0.6)
                        : const Color(0xFFCBD5E1),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      rightIcon,
                      size: 16,
                      color:
                          isDark ? colors.copperGold : const Color(0xFF0F766E),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rightLabel,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        if (rightSubtitle != null)
                          Text(
                            rightSubtitle!,
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
