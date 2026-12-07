import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../models/job_request_model.dart';
import '../../models/technician_model.dart';
import '../services/app_localization.dart';
import '../services/location_service.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import 'fixora_status_badge.dart';

/// Genuine interactive OpenStreetMap dispatch map for FIXORA Expert Dashboard.
/// Renders real street/road/locality tiles, live GPS provider marker,
/// backend-driven nearby service request markers, and category/distance filtering.
class MiniRadarMap extends StatefulWidget {
  final TechnicianModel? technician;
  final List<JobRequestModel> nearbyRequests;
  final double height;
  final Function(JobRequestModel)? onSelectRequest;
  final VoidCallback? onExpand;
  final int initialRadiusKm;
  final ValueChanged<int>? onRadiusChanged;
  final LocationSnapshot? locationSnapshot;
  final VoidCallback? onRetryLocation;

  const MiniRadarMap({
    super.key,
    required this.technician,
    required this.nearbyRequests,
    this.height = 220,
    this.onSelectRequest,
    this.onExpand,
    this.initialRadiusKm = 5,
    this.onRadiusChanged,
    this.locationSnapshot,
    this.onRetryLocation,
  });

  @override
  State<MiniRadarMap> createState() => _MiniRadarMapState();
}

class _MiniRadarMapState extends State<MiniRadarMap> {
  final MapController _mapController = MapController();
  int _selectedRadius = 5;
  double _currentZoom = 12.6;
  bool _tileLoadError = false;
  Timer? _radiusDebounce;

  @override
  void initState() {
    super.initState();
    _selectedRadius = widget.initialRadiusKm == 10 ? 10 : 5;
    _currentZoom = _selectedRadius == 10 ? 11.4 : 12.6;
  }

  @override
  void didUpdateWidget(covariant MiniRadarMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialRadiusKm != widget.initialRadiusKm &&
        (widget.initialRadiusKm == 5 || widget.initialRadiusKm == 10)) {
      _selectedRadius = widget.initialRadiusKm;
    }
    if (oldWidget.locationSnapshot?.latitude != widget.locationSnapshot?.latitude ||
        oldWidget.locationSnapshot?.longitude != widget.locationSnapshot?.longitude) {
      final center = _resolveProviderLatLng();
      if (center != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _mapController.move(center, _currentZoom);
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _radiusDebounce?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  LatLng? _resolveProviderLatLng() {
    final snap = widget.locationSnapshot;
    if (snap != null && snap.hasCoordinates) {
      return LatLng(snap.latitude!, snap.longitude!);
    }
    final tech = widget.technician;
    if (tech != null && tech.latitude != 0 && tech.longitude != 0) {
      return LatLng(tech.latitude, tech.longitude);
    }
    return null;
  }

  List<JobRequestModel> _filteredRequests(LatLng? center) {
    if (center == null) return [];
    return widget.nearbyRequests.where((req) {
      if (req.customerLatitude == 0 && req.customerLongitude == 0) return false;
      final d = LocationService.calculateStraightLineKm(
        center.latitude,
        center.longitude,
        req.customerLatitude,
        req.customerLongitude,
      );
      return d <= _selectedRadius.toDouble() + 0.2;
    }).toList();
  }

  void _switchRadius(int radius) {
    if (_selectedRadius == radius) return;
    setState(() {
      _selectedRadius = radius;
      _currentZoom = radius == 10 ? 11.4 : 12.6;
    });
    final center = _resolveProviderLatLng();
    if (center != null) {
      _mapController.move(center, _currentZoom);
    }
    _radiusDebounce?.cancel();
    _radiusDebounce = Timer(const Duration(milliseconds: 120), () {
      widget.onRadiusChanged?.call(radius);
    });
  }

  void _recenter() {
    final center = _resolveProviderLatLng();
    if (center != null) {
      _mapController.move(center, _selectedRadius == 10 ? 11.4 : 12.6);
    } else {
      widget.onRetryLocation?.call();
    }
  }

  void _zoomIn() {
    _currentZoom = (_currentZoom + 1.0).clamp(4.0, 18.0);
    _mapController.move(_mapController.camera.center, _currentZoom);
  }

  void _zoomOut() {
    _currentZoom = (_currentZoom - 1.0).clamp(4.0, 18.0);
    _mapController.move(_mapController.camera.center, _currentZoom);
  }

  Color _categoryColor(String category) {
    final c = category.toLowerCase();
    if (c.contains('vehicle') || c.contains('car') || c.contains('auto') || c.contains('bike')) {
      return FixoraColors.primaryAccent;
    }
    if (c.contains('elect') || c.contains('fan') || c.contains('wire')) {
      return FixoraColors.warning;
    }
    if (c.contains('plumb') || c.contains('pipe') || c.contains('water')) {
      return FixoraColors.info;
    }
    return FixoraColors.secondaryAccent;
  }

  IconData _categoryIcon(String category) {
    final c = category.toLowerCase();
    if (c.contains('vehicle') || c.contains('car') || c.contains('auto') || c.contains('bike')) {
      return Icons.directions_car_rounded;
    }
    if (c.contains('elect') || c.contains('fan') || c.contains('wire')) {
      return Icons.bolt_rounded;
    }
    if (c.contains('plumb') || c.contains('pipe') || c.contains('water')) {
      return Icons.water_drop_rounded;
    }
    return Icons.home_repair_service_rounded;
  }

  void _showRequestBottomSheet(JobRequestModel req, LatLng providerPos) {
    final distKm = LocationService.calculateStraightLineKm(
      providerPos.latitude,
      providerPos.longitude,
      req.customerLatitude,
      req.customerLongitude,
    );
    final catColor = _categoryColor(req.category);

    showModalBottomSheet(
      context: context,
      backgroundColor: FixoraColors.secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(FixoraSpacing.radiusXl),
        ),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: FixoraColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: FixoraSpacing.md),
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: catColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _categoryIcon(req.category),
                        color: catColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: FixoraSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            req.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FixoraTypography.titleLarge,
                          ),
                          Text(
                            'Ref: ${req.id}',
                            style: FixoraTypography.caption,
                          ),
                        ],
                      ),
                    ),
                    FixoraStatusBadge(
                      label: req.status.toUpperCase(),
                      tone: FixoraBadgeTone.accent,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: FixoraSpacing.md),
                Container(
                  padding: const EdgeInsets.all(FixoraSpacing.sm),
                  decoration: BoxDecoration(
                    color: FixoraColors.cardBackground,
                    borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
                    border: Border.all(color: FixoraColors.border),
                  ),
                  child: Column(
                    children: [
                      _sheetInfoRow(
                        Icons.straighten_rounded,
                        'Straight-line distance',
                        '~${distKm.toStringAsFixed(1)} km away',
                      ),
                      const SizedBox(height: 8),
                      _sheetInfoRow(
                        Icons.location_on_outlined,
                        'Service locality',
                        req.location,
                      ),
                      const SizedBox(height: 8),
                      _sheetInfoRow(
                        Icons.schedule_rounded,
                        'Requested',
                        req.scheduledTime.isNotEmpty
                            ? req.scheduledTime
                            : 'Immediate Dispatch',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: FixoraSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      widget.onSelectRequest?.call(req);
                    },
                    icon: const Icon(Icons.visibility_rounded, size: 18),
                    label: const Text('View Request Details'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sheetInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: FixoraColors.textMuted),
        const SizedBox(width: 8),
        Text('$label: ', style: FixoraTypography.bodySmall),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: FixoraTypography.labelMedium,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final snap = widget.locationSnapshot;
    final center = _resolveProviderLatLng();
    final pad = FixoraSpacing.horizontalPadding(context);

    // Permission or GPS state when no valid coordinates exist yet
    if (snap != null &&
        (snap.state == LocationAccessState.serviceDisabled ||
            snap.state == LocationAccessState.permissionDenied ||
            snap.state == LocationAccessState.permissionDeniedForever) &&
        center == null) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: pad),
        child: Container(
          height: widget.height,
          padding: const EdgeInsets.all(FixoraSpacing.md),
          decoration: BoxDecoration(
            color: FixoraColors.cardBackground,
            borderRadius: BorderRadius.circular(FixoraSpacing.radiusLg),
            border: Border.all(color: FixoraColors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.location_off_rounded,
                color: FixoraColors.warning,
                size: 30,
              ),
              const SizedBox(height: FixoraSpacing.xs),
              Text(
                snap.state == LocationAccessState.serviceDisabled
                    ? 'Location Services Disabled'
                    : 'Location Permission Required',
                style: FixoraTypography.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                snap.message ?? 'Enable GPS to view live map and nearby jobs.',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: FixoraTypography.bodySmall,
              ),
              const SizedBox(height: FixoraSpacing.sm),
              OutlinedButton.icon(
                onPressed: () {
                  if (snap.state == LocationAccessState.serviceDisabled) {
                    LocationService.openLocationSettings();
                  } else if (snap.state ==
                      LocationAccessState.permissionDeniedForever) {
                    LocationService.openAppSettings();
                  } else {
                    widget.onRetryLocation?.call();
                  }
                },
                icon: const Icon(Icons.my_location_rounded, size: 16),
                label: Text(
                  snap.state == LocationAccessState.permissionDeniedForever
                      ? 'Open App Settings'
                      : 'Enable Location',
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(150, 38),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (snap?.state == LocationAccessState.loading && center == null) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: pad),
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: FixoraColors.cardBackground,
            borderRadius: BorderRadius.circular(FixoraSpacing.radiusLg),
            border: Border.all(color: FixoraColors.border),
          ),
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  color: FixoraColors.primaryAccent,
                  strokeWidth: 2.5,
                ),
                SizedBox(height: 10),
                Text('Acquiring GPS location...'),
              ],
            ),
          ),
        ),
      );
    }

    final effectiveCenter = center ?? const LatLng(13.0827, 80.2707);
    final visibleRequests = _filteredRequests(center);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: pad),
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: FixoraColors.cardBackground,
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusLg),
          border: Border.all(color: FixoraColors.border),
          boxShadow: FixoraSpacing.cardShadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusLg),
          child: Stack(
            children: [
              // Real OpenStreetMap Tile Layer with subtle dark theme tint
              ColorFiltered(
                colorFilter: const ColorFilter.matrix([
                  -0.75, 0, 0, 0, 210,
                  0, -0.72, 0, 0, 215,
                  0, 0, -0.65, 0, 225,
                  0, 0, 0, 1, 0,
                ]),
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: effectiveCenter,
                    initialZoom: _currentZoom,
                    minZoom: 4,
                    maxZoom: 18,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.fixora.expert',
                      errorTileCallback: (tile, error, stackTrace) {
                        if (!_tileLoadError && mounted) {
                          setState(() => _tileLoadError = true);
                        }
                      },
                    ),
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: effectiveCenter,
                          radius: _selectedRadius * 1000.0,
                          useRadiusInMeter: true,
                          color: FixoraColors.primaryAccent
                              .withValues(alpha: 0.08),
                          borderColor: FixoraColors.primaryAccent
                              .withValues(alpha: 0.45),
                          borderStrokeWidth: 1.5,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        // Nearby Service Request Markers
                        ...visibleRequests.map((req) {
                          final color = _categoryColor(req.category);
                          return Marker(
                            point: LatLng(
                              req.customerLatitude,
                              req.customerLongitude,
                            ),
                            width: 38,
                            height: 38,
                            child: GestureDetector(
                              onTap: () => _showRequestBottomSheet(
                                req,
                                effectiveCenter,
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: FixoraColors.cardBackground,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: color, width: 2),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x66000000),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  _categoryIcon(req.category),
                                  color: color,
                                  size: 18,
                                ),
                              ),
                            ),
                          );
                        }),
                        // Provider Current Location Marker
                        if (center != null)
                          Marker(
                            point: center,
                            width: 32,
                            height: 32,
                            child: Container(
                              decoration: BoxDecoration(
                                color: FixoraColors.secondaryAccent
                                    .withValues(alpha: 0.25),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: FixoraColors.secondaryAccent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // Top-Left Distance Radius Filter (5 km / 10 km)
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: FixoraColors.secondaryBackground
                        .withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: FixoraColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [5, 10].map((km) {
                      final active = _selectedRadius == km;
                      return GestureDetector(
                        onTap: () => _switchRadius(km),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? FixoraColors.primaryAccent
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            '$km ${"km".tr(context)}',
                            style: FixoraTypography.caption.copyWith(
                              color: active
                                  ? Colors.white
                                  : FixoraColors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),

              // Top-Right Map Controls (Zoom +, Zoom -, Recenter, Expand)
              Positioned(
                top: 10,
                right: 10,
                child: Column(
                  children: [
                    _mapControlButton(
                      icon: Icons.my_location_rounded,
                      tooltip: 'Recenter',
                      onTap: _recenter,
                    ),
                    const SizedBox(height: 6),
                    _mapControlButton(
                      icon: Icons.add_rounded,
                      tooltip: 'Zoom in',
                      onTap: _zoomIn,
                    ),
                    const SizedBox(height: 6),
                    _mapControlButton(
                      icon: Icons.remove_rounded,
                      tooltip: 'Zoom out',
                      onTap: _zoomOut,
                    ),
                    if (widget.onExpand != null) ...[
                      const SizedBox(height: 6),
                      _mapControlButton(
                        icon: Icons.open_in_full_rounded,
                        tooltip: 'Full screen map',
                        onTap: widget.onExpand!,
                      ),
                    ],
                  ],
                ),
              ),

              // Subtle Tile Load Warning Banner if offline
              if (_tileLoadError)
                Positioned(
                  bottom: 8,
                  left: 10,
                  right: 54,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: FixoraColors.secondaryBackground
                          .withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: FixoraColors.border),
                    ),
                    child: Text(
                      'Map tiles offline — live GPS & markers active',
                      style: FixoraTypography.caption.copyWith(
                        color: FixoraColors.warning,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mapControlButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Material(
      color: FixoraColors.secondaryBackground.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: FixoraColors.border),
          ),
          child: Icon(icon, size: 17, color: FixoraColors.textPrimary),
        ),
      ),
    );
  }
}
