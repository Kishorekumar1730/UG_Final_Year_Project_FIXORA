import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../models/completed_job_model.dart';
import '../../models/job_request_model.dart';
import '../../services/job_service.dart';
import '../../services/technician_service.dart';
import '../../services/app_localization.dart';
import '../main_shell/main_shell_screen.dart';

class CompletedJobsScreen extends StatefulWidget {
  final bool showBottomNav;
  final String? initialTab; // 'active' | 'completed'

  const CompletedJobsScreen({
    super.key,
    this.showBottomNav = true,
    this.initialTab,
  });

  /// Broadcast notifier to switch between 'active' and 'completed' sub-tabs from any screen
  static final ValueNotifier<String?> selectedSubTabNotifier =
      ValueNotifier<String?>(null);

  static void selectSubTab(String subTab) {
    selectedSubTabNotifier.value = subTab;
  }

  @override
  State<CompletedJobsScreen> createState() => _CompletedJobsScreenState();
}

class _CompletedJobsScreenState extends State<CompletedJobsScreen> {
  String _activeTab = 'active'; // 'active' | 'completed'
  List<CompletedJobModel> _completedJobs = [];
  List<JobRequestModel> _activeJobs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialTab != null) {
      _activeTab = widget.initialTab!;
    } else if (CompletedJobsScreen.selectedSubTabNotifier.value != null) {
      _activeTab = CompletedJobsScreen.selectedSubTabNotifier.value!;
    }
    CompletedJobsScreen.selectedSubTabNotifier.addListener(_onSubTabNotified);
    _loadJobs();
  }

  void _onSubTabNotified() {
    final sub = CompletedJobsScreen.selectedSubTabNotifier.value;
    if (sub != null && mounted) {
      setState(() {
        _activeTab = sub;
      });
      _loadJobs();
    }
  }

  @override
  void didUpdateWidget(covariant CompletedJobsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != null && widget.initialTab != oldWidget.initialTab) {
      setState(() {
        _activeTab = widget.initialTab!;
      });
      _loadJobs();
    }
  }

  @override
  void dispose() {
    CompletedJobsScreen.selectedSubTabNotifier.removeListener(_onSubTabNotified);
    super.dispose();
  }

  Future<void> _loadJobs() async {
    setState(() => _isLoading = true);
    final tech = await TechnicianService.getCurrentSession();
    final comp = await JobService.getCompletedJobs(forceRefresh: true);
    final reqs = await JobService.getAllJobRequests(forceRefresh: true);
    if (!mounted) return;
    setState(() {
      _completedJobs = comp;
      _activeJobs = reqs.where((r) {
        final matchesStatus =
            r.isAccepted || r.isEnRoute || r.isArrived || r.isServiceStarted;
        if (!matchesStatus) return false;
        if (tech == null) return true;
        final profileId = tech.serviceArea['providerProfileId']?.toString();
        // Match assigned technician ID or backend provider_profile_id
        return r.acceptedBy == tech.id ||
            (profileId != null && r.acceptedBy == profileId) ||
            r.acceptedBy == null ||
            r.acceptedBy == '';
      }).toList();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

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
                      final scope = MainShellScope.of(context);
                      if (scope != null) {
                        scope.switchTab(0);
                      } else {
                        Navigator.of(context)
                            .pushNamedAndRemoveUntil('/home', (r) => false);
                      }
                    },
                  ),
                  Expanded(
                    child: Text(
                      'Completed Jobs'.tr(context),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),

            // Tab switch: Active Jobs vs Completed History
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: colors.cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _activeTab = 'active'),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 8),
                          decoration: BoxDecoration(
                            color: _activeTab == 'active'
                                ? colors.copperGold
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${"Active Dispatches".tr(context)} (${_activeJobs.length})',
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _activeTab == 'active'
                                      ? Colors.white
                                      : colors.textSecondary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _activeTab = 'completed'),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 8),
                          decoration: BoxDecoration(
                            color: _activeTab == 'completed'
                                ? colors.copperGold
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${"Completed History".tr(context)} (${_completedJobs.length})',
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _activeTab == 'completed'
                                      ? Colors.white
                                      : colors.textSecondary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Expanded(
              child: _isLoading
                  ? Center(
                      child:
                          CircularProgressIndicator(color: colors.copperGold))
                  : _activeTab == 'active'
                      ? _buildActiveJobsList(colors)
                      : _buildCompletedJobsList(colors),
            ),

            // Bottom Navigation (if not hosted inside MainShellScreen)
            if (widget.showBottomNav) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: BottomNavBar(currentTab: 'Jobs'),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActiveJobsList(ThemeColors colors) {
    if (_activeJobs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_outlined,
                size: 48, color: colors.textSecondary),
            const SizedBox(height: 10),
            Text('No ongoing active jobs'.tr(context),
                style: TextStyle(
                    color: colors.textPrimary, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
                'Accept a nearby service request from Home to start navigation.'
                    .tr(context),
                style: TextStyle(color: colors.textSecondary, fontSize: 12)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _activeJobs.length,
      itemBuilder: (context, index) {
        final job = _activeJobs[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: colors.cardGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.copperGold, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: colors.primaryDarkTeal,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: colors.copperGold),
                    ),
                    child: Text(
                      job.status.replaceAll('_', ' '),
                      style: TextStyle(
                          color: colors.copperGold,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                  Text(job.estimatedPrice,
                      style: TextStyle(
                          color: colors.copperGold,
                          fontSize: 16,
                          fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 8),
              Text(job.title,
                  style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('${job.customerName} • ${job.location}',
                  style: TextStyle(color: colors.textSecondary, fontSize: 12)),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context)
                      .pushNamed('/job_navigation', arguments: job)
                      .then((_) => _loadJobs());
                },
                icon: const Icon(Icons.navigation_rounded,
                    color: Colors.white, size: 16),
                label: Text('OPEN NAVIGATION MAP'.tr(context),
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.copperGold,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  minimumSize: const Size.fromHeight(42),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCompletedJobsList(ThemeColors colors) {
    if (_completedJobs.isEmpty) {
      return Center(
        child: Text('No completed jobs yet.'.tr(context),
            style: TextStyle(color: colors.textSecondary)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _completedJobs.length,
      itemBuilder: (context, index) {
        final job = _completedJobs[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: colors.cardGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child:
                    const Icon(Icons.check, color: AppColors.success, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(job.title,
                        style: TextStyle(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                    const SizedBox(height: 2),
                    Text('${job.customerName} • ${job.location}',
                        style: TextStyle(
                            color: colors.textSecondary, fontSize: 11.5)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('₹${job.amountEarned}',
                      style: TextStyle(
                          color: colors.copperGold,
                          fontWeight: FontWeight.w800,
                          fontSize: 16)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.star,
                          color: Color(0xFFF5B942), size: 12),
                      const SizedBox(width: 2),
                      Text('${job.rating}',
                          style: TextStyle(
                              color: colors.textPrimary, fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
