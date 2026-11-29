import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';

enum DiagnosticProgressStep {
  accepted,
  onTheWay,
  arrived,
  inProgress,
  done,
}

class DiagnosticProgressTracker extends StatelessWidget {
  final DiagnosticProgressStep currentStep;

  const DiagnosticProgressTracker({
    super.key,
    required this.currentStep,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = colors.isDark;

    final steps = [
      {'key': DiagnosticProgressStep.accepted, 'label': 'ACCEPTED'},
      {'key': DiagnosticProgressStep.onTheWay, 'label': 'ON WAY'},
      {'key': DiagnosticProgressStep.arrived, 'label': 'ARRIVED'},
      {'key': DiagnosticProgressStep.inProgress, 'label': 'IN ACTION'},
      {'key': DiagnosticProgressStep.done, 'label': 'DONE'},
    ];

    final currentIndex = steps.indexWhere((s) => s['key'] == currentStep);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colors.cardBg,
        border: Border(
          bottom: BorderSide(
            color: isDark
                ? colors.border.withOpacity(0.4)
                : const Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: List.generate(steps.length * 2 - 1, (index) {
          if (index.isOdd) {
            // Connector line
            final lineIndex = index ~/ 2;
            final isPassed = lineIndex < currentIndex;
            return Expanded(
              child: Container(
                height: 2,
                color: isPassed
                    ? colors.copperGold
                    : (isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFE2E8F0)),
              ),
            );
          }

          // Step node
          final stepIndex = index ~/ 2;
          final step = steps[stepIndex];
          final isCompleted = stepIndex < currentIndex;
          final isCurrent = stepIndex == currentIndex;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCurrent
                      ? colors.copperGold
                      : isCompleted
                          ? colors.copperGold.withOpacity(0.2)
                          : (isDark
                              ? const Color(0xFF0F172A)
                              : const Color(0xFFF1F5F9)),
                  border: Border.all(
                    color: isCurrent || isCompleted
                        ? colors.copperGold
                        : (isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFCBD5E1)),
                    width: isCurrent ? 2 : 1.2,
                  ),
                ),
                child: Center(
                  child: isCompleted
                      ? Icon(
                          Icons.check,
                          size: 11,
                          color: colors.copperGold,
                        )
                      : isCurrent
                          ? Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            )
                          : Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF475569)
                                    : const Color(0xFF94A3B8),
                                shape: BoxShape.circle,
                              ),
                            ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                step['label'] as String,
                style: TextStyle(
                  color: isCurrent
                      ? (isDark ? Colors.white : const Color(0xFF0F172A))
                      : isCompleted
                          ? colors.copperGold
                          : (isDark
                              ? const Color(0xFF64748B)
                              : const Color(0xFF94A3B8)),
                  fontSize: 8.5,
                  fontWeight: isCurrent ? FontWeight.w900 : FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
