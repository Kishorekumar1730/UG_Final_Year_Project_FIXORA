import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../models/completed_job_model.dart';
import '../../services/job_service.dart';
import '../../services/app_localization.dart';

class EarningsScreen extends StatefulWidget {
  final bool showBottomNav;
  const EarningsScreen({super.key, this.showBottomNav = true});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  List<CompletedJobModel> _completedJobs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEarnings();
  }

  Future<void> _loadEarnings() async {
    setState(() => _isLoading = true);
    final jobs = await JobService.getCompletedJobs(forceRefresh: true);
    if (!mounted) return;
    setState(() {
      _completedJobs = jobs;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final totalEarnings =
        _completedJobs.fold<int>(0, (sum, j) => sum + j.amountEarned);
    final todayEarnings = _completedJobs
        .where((j) => j.isToday)
        .fold<int>(0, (sum, j) => sum + j.amountEarned);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header with Back Arrow leading to Home
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back,
                        color: colors.copperGold, size: 24),
                    onPressed: () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      } else {
                        Navigator.of(context)
                            .pushNamedAndRemoveUntil('/profile', (r) => false);
                      }
                    },
                  ),
                  Expanded(
                    child: Text(
                      'Earnings & Payouts'.tr(context),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
            Divider(color: colors.border, height: 1),

            Expanded(
              child: RefreshIndicator(
                color: colors.copperGold,
                backgroundColor: colors.cardBg,
                onRefresh: _loadEarnings,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Main Payout Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: colors.isDark
                            ? const LinearGradient(
                                colors: [Color(0xFF003B40), Color(0xFF102326)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : LinearGradient(
                                colors: [Colors.white, const Color(0xFFFBF7F0)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: colors.copperGold.withOpacity(0.6),
                            width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: colors.copperGold.withOpacity(0.12),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            "TODAY'S TOTAL EARNINGS".tr(context),
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '₹$todayEarnings',
                            style: TextStyle(
                              color: colors.copperGold,
                              fontSize: 38,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: colors.secondaryTeal
                                  .withOpacity(colors.isDark ? 0.35 : 0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: AppColors.success.withOpacity(0.5)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.trending_up,
                                    color: AppColors.success, size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  '+12% from last week'.tr(context),
                                  style: const TextStyle(
                                      color: AppColors.success,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Stats Row
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: colors.cardGradient,
                              borderRadius: BorderRadius.circular(16),
                              border:
                                  Border.all(color: colors.border, width: 1.2),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('LIFETIME TOTAL'.tr(context),
                                    style: TextStyle(
                                        color: colors.textSecondary,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(height: 4),
                                Text('₹$totalEarnings',
                                    style: TextStyle(
                                        color: colors.textPrimary,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(height: 2),
                                Text(
                                    '${_completedJobs.length} ${"jobs completed".tr(context)}',
                                    style: TextStyle(
                                        color: colors.textSecondary,
                                        fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: colors.cardGradient,
                              borderRadius: BorderRadius.circular(16),
                              border:
                                  Border.all(color: colors.border, width: 1.2),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('PENDING CLEARANCE'.tr(context),
                                    style: TextStyle(
                                        color: colors.textSecondary,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(height: 4),
                                Text('₹0',
                                    style: TextStyle(
                                        color: colors.copperGold,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(height: 2),
                                Text('All funds cleared'.tr(context),
                                    style: TextStyle(
                                        color: colors.textSecondary,
                                        fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Settlements Header
                    Row(
                      children: [
                        Container(
                          width: 4,
                          height: 14,
                          decoration: BoxDecoration(
                            color: colors.copperGold,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'RECENT JOB SETTLEMENTS'.tr(context),
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    ..._completedJobs.map((job) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: colors.cardGradient,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: colors.border, width: 1.2),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: colors.copperGold
                                    .withOpacity(colors.isDark ? 0.18 : 0.15),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: colors.copperGold.withOpacity(0.4)),
                              ),
                              child: Icon(Icons.account_balance_wallet_outlined,
                                  color: colors.copperGold, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(job.title,
                                      style: TextStyle(
                                          color: colors.textPrimary,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 2),
                                  Text('${job.customerName} • ${job.location}',
                                      style: TextStyle(
                                          color: colors.textSecondary,
                                          fontSize: 11.5)),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('+₹${job.amountEarned}',
                                    style: TextStyle(
                                        color: colors.copperGold,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(height: 2),
                                Text('Settled'.tr(context),
                                    style: TextStyle(
                                        color: colors.textSecondary,
                                        fontSize: 10.5)),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),

            // Bottom Navigation (if not hosted inside MainShellScreen)
            if (widget.showBottomNav)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: BottomNavBar(currentTab: 'Earnings'),
              ),
          ],
        ),
      ),
    );
  }
}
