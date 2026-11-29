import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';

class DiagnosticOrderCard extends StatelessWidget {
  final String statusBadge;
  final String title;
  final String breakdown;
  final String customer;
  final String slotTarget;
  final String laborEst;
  final String paymentNote;

  const DiagnosticOrderCard({
    super.key,
    required this.statusBadge,
    required this.title,
    required this.breakdown,
    required this.customer,
    required this.slotTarget,
    required this.laborEst,
    this.paymentNote =
        'Payment mode: Online / UPI or Cash verified upon service completion.',
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = colors.isDark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              isDark ? colors.border.withOpacity(0.5) : const Color(0xFFE2E8F0),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.35 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: "DIAGNOSTIC ORDER" + Status badge (COOLING)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'DIAGNOSTIC ORDER',
                style: TextStyle(
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF162527)
                      : const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: isDark ? colors.border : const Color(0xFFBAE6FD),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  statusBadge.toUpperCase(),
                  style: TextStyle(
                    color: isDark ? colors.copperGold : const Color(0xFF0369A1),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Main title: "AC Repair & Service"
          Text(
            title,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 12),

          // SERVICE BREAKDOWN
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0C181A) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark
                    ? colors.border.withOpacity(0.3)
                    : const Color(0xFFF1F5F9),
                width: 0.8,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SERVICE BREAKDOWN',
                  style: TextStyle(
                    color: isDark
                        ? const Color(0xFF64748B)
                        : const Color(0xFF94A3B8),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  breakdown,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Customer, Slot Target, Labor Est Row
          Row(
            children: [
              Expanded(
                child: _buildDetailField(
                  label: 'CUSTOMER',
                  value: customer,
                  isDark: isDark,
                  colors: colors,
                ),
              ),
              Expanded(
                child: _buildDetailField(
                  label: 'SLOT TARGET',
                  value: slotTarget,
                  isDark: isDark,
                  colors: colors,
                ),
              ),
              Expanded(
                child: _buildDetailField(
                  label: 'LABOR / INSP. EST.',
                  value: laborEst,
                  isDark: isDark,
                  colors: colors,
                  isHighlighted: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Payment Note
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: (isDark ? Colors.white : Colors.black).withOpacity(0.04),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.verified_outlined,
                  size: 13,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    paymentNote,
                    style: TextStyle(
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                      fontSize: 10.5,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailField({
    required String label,
    required String value,
    required bool isDark,
    required ThemeColors colors,
    bool isHighlighted = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: isHighlighted
                ? (isDark ? colors.copperGold : const Color(0xFFC77A3B))
                : colors.textPrimary,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
