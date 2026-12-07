import 'package:flutter/material.dart';
import '../../models/job_request_model.dart';
import '../../models/technician_model.dart';
import '../../services/job_service.dart';
import '../../services/location_service.dart';
import '../../services/technician_service.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../widgets/mini_radar_map.dart';
import '../../widgets/service_request_card.dart';

class ServiceRequestsMapScreen extends StatefulWidget {
  const ServiceRequestsMapScreen({super.key});

  @override
  State<ServiceRequestsMapScreen> createState() =>
      _ServiceRequestsMapScreenState();
}

class _ServiceRequestsMapScreenState extends State<ServiceRequestsMapScreen> {
  TechnicianModel? _technician;
  List<JobRequestModel> _requests = [];
  JobRequestModel? _selectedRequest;
  LocationSnapshot _locationSnapshot = const LocationSnapshot(
    state: LocationAccessState.loading,
  );
  int _selectedRadiusKm = 10;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData({bool forceRefresh = false}) async {
    setState(() => _isLoading = true);
    final locFuture = LocationService.resolveCurrentLocation();
    final tech =
        await TechnicianService.getCurrentSession(forceRemote: forceRefresh);
    List<JobRequestModel> reqs = [];
    if (tech != null) {
      reqs = await JobService.getNearbyRequestsForTechnician(
        tech,
        forceRefresh: forceRefresh,
      );
    }
    final loc = await locFuture;
    if (!mounted) return;
    setState(() {
      _technician = tech;
      _requests = reqs;
      _locationSnapshot = loc;
      _selectedRequest = reqs.isNotEmpty ? reqs.first : null;
      _isLoading = false;
    });
  }

  void _onAccept(JobRequestModel req) async {
    final res = await JobService.acceptJobRequest(req.id, _technician);
    if (!mounted) return;
    if (res['success'] == true) {
      await TechnicianService.setAvailabilityStatus('BUSY');
      if (!mounted) return;
      final updatedReq = res['job'] as JobRequestModel;
      Navigator.of(context)
          .pushReplacementNamed('/job_navigation', arguments: updatedReq);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: FixoraColors.error,
          content: Text(res['message'] ?? 'Could not accept request.'),
        ),
      );
      _loadData(forceRefresh: true);
    }
  }

  void _onDecline(JobRequestModel req) async {
    await JobService.updateJobStatus(
      requestId: req.id,
      newStatus: 'DECLINED',
      technician: _technician,
    );
    if (!mounted) return;
    _loadData(forceRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: AppBar(
        backgroundColor: FixoraColors.primaryBackground,
        title: const Text('Dispatch Map'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded,
                color: FixoraColors.primaryAccent),
            tooltip: 'Refresh Map',
            onPressed: () => _loadData(forceRefresh: true),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: FixoraColors.primaryAccent,
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: FixoraColors.cardBackground,
                      borderRadius:
                          BorderRadius.circular(FixoraSpacing.radiusMd),
                      border: Border.all(color: FixoraColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.my_location_rounded,
                            color: FixoraColors.secondaryAccent, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _technician?.serviceAreaLocality ?? 'Chennai',
                                style: FixoraTypography.labelMedium,
                              ),
                              Text(
                                '${_requests.length} eligible requests • $_selectedRadiusKm km radius',
                                style: FixoraTypography.caption,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: FixoraColors.successSoftFill,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: FixoraColors.success.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            'LIVE GPS',
                            style: FixoraTypography.caption.copyWith(
                              color: FixoraColors.success,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return MiniRadarMap(
                        technician: _technician,
                        nearbyRequests: _requests,
                        initialRadiusKm: _selectedRadiusKm,
                        locationSnapshot: _locationSnapshot,
                        onRetryLocation: () => _loadData(forceRefresh: true),
                        onRadiusChanged: (r) {
                          setState(() => _selectedRadiusKm = r);
                        },
                        height: constraints.maxHeight,
                        onSelectRequest: (req) {
                          setState(() => _selectedRequest = req);
                          Navigator.of(context)
                              .pushNamed('/request_details', arguments: req)
                              .then((_) => _loadData(forceRefresh: true));
                        },
                      );
                    },
                  ),
                ),
                if (_selectedRequest != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 12),
                    child: ServiceRequestCard(
                      request: _selectedRequest!,
                      technician: _technician,
                      onViewDetails: () {
                        Navigator.of(context)
                            .pushNamed('/request_details',
                                arguments: _selectedRequest)
                            .then((_) => _loadData(forceRefresh: true));
                      },
                      onAccept: () => _onAccept(_selectedRequest!),
                      onReject: () => _onDecline(_selectedRequest!),
                    ),
                  ),
              ],
            ),
    );
  }
}
