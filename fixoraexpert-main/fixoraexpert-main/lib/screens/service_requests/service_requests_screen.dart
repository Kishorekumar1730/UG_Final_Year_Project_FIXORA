import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../models/job_request_model.dart';
import '../../models/technician_model.dart';
import '../../services/job_service.dart';
import '../../services/technician_service.dart';
import '../../services/app_localization.dart';
import '../../widgets/service_request_card.dart';
import '../main_shell/main_shell_screen.dart';

class ServiceRequestsScreen extends StatefulWidget {
  final bool showBottomNav;
  const ServiceRequestsScreen({super.key, this.showBottomNav = true});

  @override
  State<ServiceRequestsScreen> createState() => _ServiceRequestsScreenState();
}

class _ServiceRequestsScreenState extends State<ServiceRequestsScreen> {
  TechnicianModel? _technician;
  List<JobRequestModel> _requests = [];
  bool _isLoading = false;
  String _selectedCategory = 'All';
  StreamSubscription<List<JobRequestModel>>? _streamSubscription;

  final List<String> _filterCategories = [
    'All',
    'Electrical',
    'HVAC & AC',
    'Plumbing',
    'Appliance Repair',
    'Carpentry',
    'Painting',
    'Solar & Inverter',
  ];

  @override
  void initState() {
    super.initState();
    _technician = TechnicianService.currentSessionSync;
    _isLoading = _technician == null;
    _loadRequests();
  }

  @override
  void dispose() {
    _streamSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadRequests({bool forceNewDaily = false}) async {
    final tech = await TechnicianService.getCurrentSession(forceRemote: forceNewDaily);
    List<JobRequestModel> reqs = [];
    if (tech != null) {
      if (forceNewDaily) {
        await JobService.ensureDailyRequestsForTechnician(tech, forceNew: true);
      }
      reqs = await JobService.getNearbyRequestsForTechnician(tech, forceRefresh: forceNewDaily);
      // Live synchronization backed by FIXORA backend & local stream
      _streamSubscription?.cancel();
      _streamSubscription =
          JobService.streamNearbyRequestsForTechnician(tech).listen((liveReqs) {
        if (!mounted) return;
        setState(() {
          _requests = liveReqs;
        });
      }, onError: (err) {
        debugPrint('[ServiceRequestsScreen] Real-time stream note: $err');
      });
    }
    if (!mounted) return;
    setState(() {
      _technician = tech;
      _requests = reqs;
      _isLoading = false;
    });
  }

  void _onAccept(JobRequestModel req) async {
    final colors = AppColors.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: colors.cardBg,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colors.border)),
          title: Text('Accept ${req.title}?',
              style: TextStyle(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16)),
          content: Text(
            'Distance: ${req.distance}\nEstimated Travel: ${req.estimatedTravelTime}\nLocation: ${req.location}',
            style: TextStyle(color: colors.textSecondary, height: 1.4),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text('CANCEL',
                    style: TextStyle(color: colors.textSecondary))),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style:
                  ElevatedButton.styleFrom(backgroundColor: colors.copperGold),
              child: const Text('ACCEPT',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      final res = await JobService.acceptJobRequest(req.id, _technician);
      if (!mounted) return;
      if (res['success'] == true) {
        await TechnicianService.setAvailabilityStatus('BUSY');
        final updatedReq = res['job'] as JobRequestModel;
        Navigator.of(context)
            .pushNamed('/job_navigation', arguments: updatedReq)
            .then((_) => _loadRequests());
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: colors.cardBg,
            content: Row(
              children: [
                const Icon(Icons.info_outline,
                    color: Color(0xFFF87171), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    res['message'] ?? 'Could not accept job.',
                    style: TextStyle(
                        color: colors.textPrimary, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        );
        _loadRequests();
      }
    }
  }

  void _onReject(JobRequestModel req) async {
    final colors = AppColors.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: colors.cardBg,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colors.border)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.close_rounded,
                    color: AppColors.error, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Decline Request?'.tr(context),
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            '${"Are you sure you want to decline this request from".tr(context)} ${req.customerName}?',
            style: TextStyle(color: colors.textSecondary, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'CANCEL'.tr(context),
                style: TextStyle(color: colors.textSecondary),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'DECLINE'.tr(context),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await JobService.updateJobStatus(
        requestId: req.id,
        newStatus: 'DECLINED',
        technician: _technician,
      );
      if (!mounted) return;
      _loadRequests();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    final filtered = _selectedCategory == 'All'
        ? _requests
        : _requests
            .where((r) => r.category
                .toLowerCase()
                .contains(_selectedCategory.toLowerCase()))
            .toList();

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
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
                      'Service Requests'.tr(context),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.refresh,
                        color: colors.copperGold, size: 22),
                    tooltip: 'Fetch New Daily Requests',
                    onPressed: () {
                      setState(() => _isLoading = true);
                      _loadRequests(forceNewDaily: true);
                    },
                  ),
                  IconButton(
                    icon: Icon(Icons.map_outlined,
                        color: colors.copperGold, size: 22),
                    onPressed: () => Navigator.of(context)
                        .pushNamed('/map')
                        .then((_) => _loadRequests()),
                  ),
                ],
              ),
            ),

            // Sector & Radius Info Bar
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: colors.cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.location_on,
                            color: colors.copperGold, size: 15),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _technician?.serviceAreaLocality ?? 'Sector 48',
                            style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => Navigator.of(context)
                        .pushNamed('/service_area')
                        .then((_) => _loadRequests()),
                    child: Text(
                      'Radius: ${_technician?.serviceRadiusKm ?? 10} km ⚙',
                      style: TextStyle(
                          color: colors.copperGold,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Category Filter Bar
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Row(
                children: _filterCategories.map((cat) {
                  final isSel = _selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(cat.tr(context)),
                      selected: isSel,
                      selectedColor: colors.copperGold.withOpacity(0.25),
                      backgroundColor: colors.cardBg,
                      labelStyle: TextStyle(
                        color: isSel ? colors.copperGold : colors.textSecondary,
                        fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                        fontSize: 12,
                      ),
                      side: BorderSide(
                          color: isSel ? colors.copperGold : colors.border),
                      onSelected: (val) {
                        if (val) setState(() => _selectedCategory = cat);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),

            // Request List
            Expanded(
              child: _isLoading
                  ? Center(
                      child:
                          CircularProgressIndicator(color: colors.copperGold))
                  : RefreshIndicator(
                      onRefresh: () => _loadRequests(forceNewDaily: true),
                      color: colors.copperGold,
                      backgroundColor: colors.cardBg,
                      child: filtered.isEmpty
                          ? SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: Container(
                                height: MediaQuery.of(context).size.height * 0.55,
                                alignment: Alignment.center,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 24),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.near_me_disabled_outlined,
                                        size: 48, color: colors.textSecondary),
                                    const SizedBox(height: 12),
                                    Text(
                                        'No requests found in this radius'
                                            .tr(context),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            color: colors.textPrimary,
                                            fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 4),
                                    Text(
                                        'You can increase your service radius in Service Area settings.'
                                            .tr(context),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            color: colors.textSecondary,
                                            fontSize: 12)),
                                    const SizedBox(height: 20),
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        setState(() => _isLoading = true);
                                        _loadRequests(forceNewDaily: true);
                                      },
                                      icon: const Icon(Icons.sync, size: 18),
                                      label: Text(
                                          'Fetch New Daily Requests'.tr(context)),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: colors.copperGold,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12)),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.only(bottom: 16),
                              itemCount: filtered.length,
                              itemBuilder: (context, index) {
                                final req = filtered[index];
                                return ServiceRequestCard(
                                  request: req,
                                  technician: _technician,
                                  onViewDetails: () {
                                    Navigator.of(context)
                                        .pushNamed(
                                          '/request_details',
                                          arguments: req,
                                        )
                                        .then((_) => _loadRequests());
                                  },
                                  onAccept: () => _onAccept(req),
                                  onReject: () => _onReject(req),
                                );
                              },
                            ),
                    ),
            ),

            // Bottom Nav Bar (if not hosted inside MainShellScreen)
            if (widget.showBottomNav) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: BottomNavBar(currentTab: 'Requests'),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}
