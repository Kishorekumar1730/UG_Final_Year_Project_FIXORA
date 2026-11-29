import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../models/job_request_model.dart';
import '../../models/technician_model.dart';
import '../services/app_localization.dart';

/// Clean, Professional Service-Dispatch Radar Map Widget for FIXORA Expert Home.
///
/// Features:
/// - 5 km first (default) and 10 km radius toggle pill on the map
/// - Concentric 5 km & 10 km radar zone range rings
/// - Smart Clustering: Combines overlapping requests into clean numbered cluster badges (eliminating clutter)
/// - Clean trade pins (⚡ Electrical, 🔧 Plumbing, 🏠 Other) for isolated requests
/// - Technician marker (Anna Nagar + Cyan beacon) rendered ON TOP of all pins
/// - Smooth animated zoom & pan with cluster zoom-in on tap
/// - Clean dynamic trade summary bar at the bottom
class MiniRadarMap extends StatefulWidget {
  final TechnicianModel? technician;
  final List<JobRequestModel> nearbyRequests;
  final double height;
  final Function(JobRequestModel)? onSelectRequest;
  final VoidCallback? onExpand;
  final int initialRadiusKm;
  final ValueChanged<int>? onRadiusChanged;

  const MiniRadarMap({
    super.key,
    required this.technician,
    required this.nearbyRequests,
    this.height = 230,
    this.onSelectRequest,
    this.onExpand,
    this.initialRadiusKm = 5,
    this.onRadiusChanged,
  });

  @override
  State<MiniRadarMap> createState() => _MiniRadarMapState();
}

class _MiniRadarMapState extends State<MiniRadarMap>
    with SingleTickerProviderStateMixin {
  late AnimationController _zoomAnimController;

  int _selectedRadius = 5; // 5 km first (default), then 10 km

  double _currentZoom = 1.0;
  double _startZoom = 1.0;
  double _targetZoom = 1.0;

  Offset _panOffset = Offset.zero;
  Offset _startPan = Offset.zero;
  Offset _targetPan = Offset.zero;

  // Selected single request
  JobRequestModel? _selectedRequest;
  Offset? _selectedRequestOffset;

  // Selected cluster
  _MapCluster? _selectedCluster;

  @override
  void initState() {
    super.initState();
    _selectedRadius = widget.initialRadiusKm == 10 ? 10 : 5;
    _zoomAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    )..addListener(() {
        final t = CurvedAnimation(
          parent: _zoomAnimController,
          curve: Curves.easeOutCubic,
        ).value;
        setState(() {
          _currentZoom = _startZoom + (_targetZoom - _startZoom) * t;
          _panOffset = Offset(
            _startPan.dx + (_targetPan.dx - _startPan.dx) * t,
            _startPan.dy + (_targetPan.dy - _startPan.dy) * t,
          );
        });
      });
  }

  @override
  void dispose() {
    _zoomAnimController.dispose();
    super.dispose();
  }

  void _switchRadius(int radius) {
    if (_selectedRadius == radius) return;
    setState(() {
      _selectedRadius = radius;
      _selectedRequest = null;
      _selectedRequestOffset = null;
      _selectedCluster = null;
      _panOffset = Offset.zero;
      _currentZoom = 1.0;
    });
    widget.onRadiusChanged?.call(radius);
  }

  void _animateToZoom(double targetZoom, {Offset? targetPan}) {
    _startZoom = _currentZoom;
    _targetZoom = targetZoom.clamp(0.8, 2.4);
    _startPan = _panOffset;
    _targetPan = targetPan ?? _panOffset;
    _zoomAnimController.forward(from: 0.0);
  }

  void _zoomIn() {
    _animateToZoom(_currentZoom + 0.35);
  }

  void _zoomOut() {
    _animateToZoom(_currentZoom - 0.35, targetPan: Offset.zero);
    if (_selectedRequest != null || _selectedCluster != null) {
      setState(() {
        _selectedRequest = null;
        _selectedRequestOffset = null;
        _selectedCluster = null;
      });
    }
  }

  void _zoomIntoCluster(_MapCluster cluster) {
    // Zoom in toward cluster center and dismiss cluster popup
    final targetPan = Offset(-cluster.center.dx * 0.45, -cluster.center.dy * 0.45);
    setState(() {
      _selectedCluster = null;
    });
    _animateToZoom(_currentZoom + 0.45, targetPan: targetPan);
  }

  double _getDistanceKm(JobRequestModel req, double tLat, double tLon) {
    if (req.distanceKm > 0) return req.distanceKm;
    // Haversine fallback
    const p = 0.017453292519943295;
    final a = 0.5 -
        math.cos((req.customerLatitude - tLat) * p) / 2 +
        math.cos(tLat * p) *
            math.cos(req.customerLatitude * p) *
            (1 - math.cos((req.customerLongitude - tLon) * p)) /
            2;
    return 12742 * math.asin(math.sqrt(a));
  }

  List<JobRequestModel> _getFilteredRequests() {
    final tech = widget.technician;
    final tLat = tech?.latitude ?? 13.0827;
    final tLon = tech?.longitude ?? 80.2107;

    return widget.nearbyRequests.where((req) {
      final d = _getDistanceKm(req, tLat, tLon);
      return d <= _selectedRadius.toDouble() + 0.2; // slight tolerance
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tech = widget.technician;
    final locality = tech?.serviceAreaLocality ?? 'Anna Nagar';

    final filteredRequests = _getFilteredRequests();

    // Compute trade counts dynamically from active filtered requests
    int electricalCount = 0;
    int plumbingCount = 0;
    int otherCount = 0;

    for (final req in filteredRequests) {
      final cat = req.category.toLowerCase();
      if (cat.contains('elect') || cat.contains('wire') || cat.contains('power')) {
        electricalCount++;
      } else if (cat.contains('plumb') || cat.contains('water') || cat.contains('pipe')) {
        plumbingCount++;
      } else {
        otherCount++;
      }
    }

    return Container(
      height: widget.height,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: colors.isDark ? const Color(0xFF07191C) : const Color(0xFFECE4D8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(colors.isDark ? 0.16 : 0.40),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(colors.isDark ? 0.40 : 0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final mapSize = Size(constraints.maxWidth, constraints.maxHeight);

          // Calculate neat, clustered positions (no overlapping clumps)
          final clusters = _buildClusters(filteredRequests, mapSize);

          return GestureDetector(
            onTap: () {
              // Tap on empty map space dismisses popup
              if (_selectedRequest != null || _selectedCluster != null) {
                setState(() {
                  _selectedRequest = null;
                  _selectedRequestOffset = null;
                  _selectedCluster = null;
                });
              }
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // 1. Clean Map Canvas with Roads & 5 km / 10 km Radar Rings
                CustomPaint(
                  size: mapSize,
                  painter: _CleanDispatchMapPainter(
                    zoom: _currentZoom,
                    panOffset: _panOffset,
                    isDark: colors.isDark,
                    activeRadiusKm: _selectedRadius,
                  ),
                ),

                // 2. Clean Service Pins & Numbered Cluster Badges (Neat & Spaced)
                ...clusters.map((cluster) {
                  final pt = cluster.center;
                  if (cluster.requests.length == 1) {
                    final req = cluster.requests.first;
                    return Center(
                      child: Transform.translate(
                        offset: pt,
                        child: _buildTradePin(req, pt, colors),
                      ),
                    );
                  } else {
                    return Center(
                      child: Transform.translate(
                        offset: pt,
                        child: _buildClusterBadge(cluster, colors),
                      ),
                    );
                  }
                }),

                // 3. Distinct Blue/Cyan Technician Marker (ON TOP of all pins!)
                Center(
                  child: Transform.translate(
                    offset: _panOffset,
                    child: _buildTechnicianMarker(locality),
                  ),
                ),

                // 4. Floating Single Request Detail Popup
                if (_selectedRequest != null && _selectedRequestOffset != null)
                  _buildFloatingPopup(
                      _selectedRequest!, _selectedRequestOffset!, mapSize, colors),

                // 5. Floating Cluster Details Popup
                if (_selectedCluster != null)
                  _buildClusterPopup(_selectedCluster!, mapSize, colors),

                // 6. Interactive 5 km / 10 km Radius Switcher (Top Left)
                Positioned(
                  top: 10,
                  left: 12,
                  child: _buildRadiusSelector(colors),
                ),

                // 7. Zoom Controls (+ / -) on Top Right
                Positioned(
                  right: 10,
                  top: 10,
                  child: _buildZoomControls(colors),
                ),

                // 8. Bottom Trade Summary Bar
                Positioned(
                  bottom: 8,
                  left: 10,
                  right: 10,
                  child: _buildTradeSummaryBar(
                    electricalCount: electricalCount,
                    plumbingCount: plumbingCount,
                    otherCount: otherCount,
                    colors: colors,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Interactive [ 5 km ] [ 10 km ] Segment Pill
  Widget _buildRadiusSelector(ThemeColors colors) {
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: const Color(0xFF041416).withOpacity(0.85),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withOpacity(0.18),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildRadiusButton(5, '5 km', colors),
          const SizedBox(width: 2),
          _buildRadiusButton(10, '10 km', colors),
        ],
      ),
    );
  }

  Widget _buildRadiusButton(int radius, String label, ThemeColors colors) {
    final isSelected = _selectedRadius == radius;
    return GestureDetector(
      onTap: () => _switchRadius(radius),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE27C34) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFFE27C34).withOpacity(0.4),
                    blurRadius: 6,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              const Icon(Icons.radar_rounded, color: Colors.white, size: 10.5),
              const SizedBox(width: 3),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white.withOpacity(0.65),
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds smart spatial clusters to completely prevent overlapping "kasa kasa" blobs
  List<_MapCluster> _buildClusters(
      List<JobRequestModel> requests, Size mapSize) {
    final tech = widget.technician;
    final tLat = tech?.latitude ?? 13.0827;
    final tLon = tech?.longitude ?? 80.2107;

    final boundsX = (mapSize.width / 2) - 22;
    final boundsY = (mapSize.height / 2) - 32;

    // Scale according to the active radius (5 km or 10 km)
    final radiusDeg = _selectedRadius / 111.0;
    final scale = (math.min(boundsX, boundsY) * 0.82) / radiusDeg;

    // 1. Compute raw screen offsets
    final initialPoints = <_PositionedMarker>[];
    for (int i = 0; i < requests.length; i++) {
      final req = requests[i];
      final dLat = req.customerLatitude - tLat;
      final dLon = req.customerLongitude - tLon;

      final hash = req.id.hashCode;
      final jx = ((hash % 11) - 5) * 1.4;
      final jy = (((hash ~/ 11) % 11) - 5) * 1.4;

      double dx = (dLon * scale + jx) * _currentZoom + _panOffset.dx;
      double dy = (-dLat * scale + jy) * _currentZoom + _panOffset.dy;

      final dist = math.sqrt(dx * dx + dy * dy);
      final maxRadius = math.min(boundsX, boundsY);

      if (dist > maxRadius) {
        final angle = math.atan2(dy, dx);
        final spreadAngle = angle + (((hash % 7) - 3) * 0.08);
        final r = maxRadius - ((hash % 4) * 3.0);
        dx = (math.cos(spreadAngle) * r).clamp(-boundsX, boundsX);
        dy = (math.sin(spreadAngle) * r).clamp(-boundsY, boundsY);
      } else {
        dx = dx.clamp(-boundsX, boundsX);
        dy = dy.clamp(-boundsY, boundsY);
      }

      initialPoints.add(_PositionedMarker(request: req, offset: Offset(dx, dy)));
    }

    // 2. Spatial Clustering: Group points within 28 pixels into clusters
    final clusters = <_MapCluster>[];
    const clusterDistanceThreshold = 28.0;

    for (final pt in initialPoints) {
      bool addedToCluster = false;
      for (final cluster in clusters) {
        if ((cluster.center - pt.offset).distance <= clusterDistanceThreshold) {
          cluster.requests.add(pt.request);
          // Recalculate cluster centroid smoothly
          final n = cluster.requests.length.toDouble();
          cluster.center = Offset(
            (cluster.center.dx * (n - 1) + pt.offset.dx) / n,
            (cluster.center.dy * (n - 1) + pt.offset.dy) / n,
          );
          addedToCluster = true;
          break;
        }
      }
      if (!addedToCluster) {
        clusters.add(_MapCluster(center: pt.offset, requests: [pt.request]));
      }
    }

    // 3. Collision avoidance relaxation pass to keep pins neatly separated
    for (int i = 0; i < clusters.length; i++) {
      for (int j = i + 1; j < clusters.length; j++) {
        final delta = clusters[i].center - clusters[j].center;
        final d = delta.distance;
        if (d < 24.0 && d > 0.1) {
          final push = (24.0 - d) / 2.0;
          final normal = Offset(delta.dx / d, delta.dy / d);
          clusters[i].center = Offset(
            (clusters[i].center.dx + normal.dx * push).clamp(-boundsX, boundsX),
            (clusters[i].center.dy + normal.dy * push).clamp(-boundsY, boundsY),
          );
          clusters[j].center = Offset(
            (clusters[j].center.dx - normal.dx * push).clamp(-boundsX, boundsX),
            (clusters[j].center.dy - normal.dy * push).clamp(-boundsY, boundsY),
          );
        }
      }
    }

    return clusters;
  }

  /// Distinct blue/cyan technician location marker (Center beacon)
  Widget _buildTechnicianMarker(String locality) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Micro location tag
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFF031E24).withOpacity(0.95),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: const Color(0xFF00E5FF).withOpacity(0.7),
              width: 0.9,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.4),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.my_location_rounded,
                  color: Color(0xFF00E5FF), size: 8),
              const SizedBox(width: 3),
              Text(
                locality,
                style: const TextStyle(
                  color: Color(0xFF00E5FF),
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        // Blue/cyan beacon dot with soft cyan glow
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF00B4D8),
            border: Border.all(color: Colors.white, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00E5FF).withOpacity(0.65),
                blurRadius: 10,
                spreadRadius: 1.5,
              ),
            ],
          ),
          child: const Center(
            child: Icon(Icons.navigation_rounded, color: Colors.white, size: 10),
          ),
        ),
      ],
    );
  }

  /// Small clean trade-specific orange pin for single requests
  Widget _buildTradePin(
      JobRequestModel req, Offset markerOffset, ThemeColors colors) {
    final isSelected = _selectedRequest?.id == req.id;
    final iconData = _getTradeIcon(req.category);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() {
          if (_selectedRequest?.id == req.id) {
            _selectedRequest = null;
            _selectedRequestOffset = null;
          } else {
            _selectedRequest = req;
            _selectedRequestOffset = markerOffset;
            _selectedCluster = null;
          }
        });
      },
      child: AnimatedScale(
        scale: isSelected ? 1.25 : 1.0,
        duration: const Duration(milliseconds: 180),
        child: Container(
          width: 23,
          height: 23,
          decoration: BoxDecoration(
            color: const Color(0xFFE27C34), // FIXORA Orange accent
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? Colors.white : Colors.white.withOpacity(0.95),
              width: isSelected ? 2.0 : 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFE27C34)
                    .withOpacity(isSelected ? 0.65 : 0.40),
                blurRadius: isSelected ? 9 : 4.5,
                offset: const Offset(0, 1.5),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              iconData,
              color: Colors.white,
              size: 12,
            ),
          ),
        ),
      ),
    );
  }

  /// Clean, compact Cluster Badge with request count (e.g. "8", "15")
  Widget _buildClusterBadge(_MapCluster cluster, ThemeColors colors) {
    final count = cluster.requests.length;
    final isSelected = _selectedCluster == cluster;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() {
          if (_selectedCluster == cluster) {
            _selectedCluster = null;
          } else {
            _selectedCluster = cluster;
            _selectedRequest = null;
            _selectedRequestOffset = null;
          }
        });
      },
      child: AnimatedScale(
        scale: isSelected ? 1.22 : 1.0,
        duration: const Duration(milliseconds: 180),
        child: Container(
          width: 27,
          height: 27,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE27C34), Color(0xFFC45A1A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white,
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFE27C34).withOpacity(0.55),
                blurRadius: 8,
                spreadRadius: 1,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Compact floating popup for a single tapped pin
  Widget _buildFloatingPopup(JobRequestModel req, Offset markerOffset,
      Size mapSize, ThemeColors colors) {
    final isUrgent = req.urgency.toLowerCase() == 'high' ||
        req.urgency.toLowerCase() == 'emergency';
    final tradeName = _getTradeDisplayName(req.category);

    final centerX = (mapSize.width / 2) + markerOffset.dx;
    final centerY = (mapSize.height / 2) + markerOffset.dy;

    final showAbove = centerY > 80;
    final topPos = showAbove ? (centerY - 68) : (centerY + 16);
    final leftPos = (centerX - 70).clamp(10.0, mapSize.width - 150.0);

    return Positioned(
      top: topPos,
      left: leftPos,
      child: GestureDetector(
        onTap: () => widget.onSelectRequest?.call(req),
        child: Container(
          width: 140,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFF082226).withOpacity(0.96),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: colors.copperGold, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.55),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(_getTradeIcon(req.category),
                      color: colors.copperGold, size: 12),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      tradeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${req.distance} away',
                style: TextStyle(
                  color: colors.copperGold,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 1),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isUrgent ? 'High Priority' : 'Standard Priority',
                    style: TextStyle(
                      color: isUrgent
                          ? const Color(0xFFEF4444)
                          : colors.textSecondary,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded,
                      color: Colors.white70, size: 8),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Compact floating popup for a tapped cluster badge
  Widget _buildClusterPopup(
      _MapCluster cluster, Size mapSize, ThemeColors colors) {
    final centerX = (mapSize.width / 2) + cluster.center.dx;
    final centerY = (mapSize.height / 2) + cluster.center.dy;

    final showAbove = centerY > 85;
    final topPos = showAbove ? (centerY - 72) : (centerY + 18);
    final leftPos = (centerX - 80).clamp(10.0, mapSize.width - 170.0);

    int elect = 0;
    int plumb = 0;
    int other = 0;
    for (final r in cluster.requests) {
      final c = r.category.toLowerCase();
      if (c.contains('elect') || c.contains('wire')) {
        elect++;
      } else if (c.contains('plumb')) {
        plumb++;
      } else {
        other++;
      }
    }

    return Positioned(
      top: topPos,
      left: leftPos,
      child: Container(
        width: 160,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF061E21).withOpacity(0.96),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: const Color(0xFFE27C34), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.55),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.hub_rounded,
                    color: Color(0xFFE27C34), size: 13),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '${cluster.requests.length} Requests Cluster',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              [
                if (elect > 0) '⚡ $elect',
                if (plumb > 0) '🔧 $plumb',
                if (other > 0) '🏠 $other',
              ].join('  •  '),
              style: TextStyle(
                color: colors.copperGold,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: () => _zoomIntoCluster(cluster),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 3.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE27C34).withOpacity(0.22),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                      color: const Color(0xFFE27C34).withOpacity(0.6), width: 0.8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.zoom_in_rounded, color: Colors.white, size: 12),
                    SizedBox(width: 4),
                    Text(
                      'ZOOM IN TO VIEW',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Compact + and - Zoom Controls on Top Right
  Widget _buildZoomControls(ThemeColors colors) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF041416).withOpacity(0.85),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.white.withOpacity(0.16),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: _zoomIn,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            child: const Padding(
              padding: EdgeInsets.all(5),
              child: Icon(Icons.add_rounded, color: Color(0xFFE27C34), size: 16),
            ),
          ),
          Container(
            width: 18,
            height: 1,
            color: Colors.white.withOpacity(0.12),
          ),
          InkWell(
            onTap: _zoomOut,
            borderRadius:
                const BorderRadius.vertical(bottom: Radius.circular(8)),
            child: const Padding(
              padding: EdgeInsets.all(5),
              child:
                  Icon(Icons.remove_rounded, color: Color(0xFFE27C34), size: 16),
            ),
          ),
        ],
      ),
    );
  }

  /// Compact Trade Summary Bar at the Bottom inside the Map Card
  Widget _buildTradeSummaryBar({
    required int electricalCount,
    required int plumbingCount,
    required int otherCount,
    required ThemeColors colors,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF051719).withOpacity(0.90),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: Colors.white.withOpacity(0.10),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildSummaryItem('⚡', '$electricalCount Electrical', colors),
          Text(
            '|',
            style: TextStyle(
              color: Colors.white.withOpacity(0.20),
              fontSize: 11,
            ),
          ),
          _buildSummaryItem('🔧', '$plumbingCount Plumbing', colors),
          Text(
            '|',
            style: TextStyle(
              color: Colors.white.withOpacity(0.20),
              fontSize: 11,
            ),
          ),
          _buildSummaryItem('🏠', '$otherCount Other', colors),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String symbol, String label, ThemeColors colors) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(symbol, style: const TextStyle(fontSize: 10)),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  IconData _getTradeIcon(String category) {
    final cat = category.toLowerCase();
    if (cat.contains('elect') || cat.contains('wire') || cat.contains('power')) {
      return Icons.bolt_rounded;
    }
    if (cat.contains('plumb') || cat.contains('water') || cat.contains('pipe')) {
      return Icons.build_rounded;
    }
    return Icons.home_repair_service_rounded;
  }

  String _getTradeDisplayName(String category) {
    final cat = category.toLowerCase();
    if (cat.contains('elect') || cat.contains('wire')) {
      return 'Electrical';
    }
    if (cat.contains('plumb') || cat.contains('pipe')) {
      return 'Plumbing';
    }
    return 'Home Service';
  }
}

class _PositionedMarker {
  final JobRequestModel request;
  final Offset offset;

  _PositionedMarker({required this.request, required this.offset});
}

class _MapCluster {
  Offset center;
  final List<JobRequestModel> requests;

  _MapCluster({required this.center, required this.requests});
}

/// Subtle, Clutter-Free Map Painter with Roads & 5 km / 10 km Radar Rings
class _CleanDispatchMapPainter extends CustomPainter {
  final double zoom;
  final Offset panOffset;
  final bool isDark;
  final int activeRadiusKm;

  _CleanDispatchMapPainter({
    required this.zoom,
    required this.panOffset,
    required this.isDark,
    required this.activeRadiusKm,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Clean Deep Midnight Teal Background
    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF07191C) : const Color(0xFFECE3D6);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final z = zoom.clamp(0.8, 1.6);
    final center = Offset(size.width / 2 + panOffset.dx, size.height / 2 + panOffset.dy);

    final boundsX = (size.width / 2) - 22;
    final boundsY = (size.height / 2) - 32;
    final baseRadarRadius = math.min(boundsX, boundsY) * 0.82;

    // Calculate ring radii relative to the active radius view
    final r5 = (5.0 / activeRadiusKm) * baseRadarRadius * z;
    final r10 = (10.0 / activeRadiusKm) * baseRadarRadius * z;

    // 2. Concentric Radar Rings (5 km & 10 km)
    // 5 km Ring
    final ring5Paint = Paint()
      ..color = (activeRadiusKm == 5
              ? const Color(0xFF00E5FF)
              : const Color(0xFF0F363C))
          .withOpacity(isDark ? 0.35 : 0.40)
      ..style = PaintingStyle.stroke
      ..strokeWidth = activeRadiusKm == 5 ? 1.5 : 1.0;
    canvas.drawCircle(center, r5, ring5Paint);

    // 10 km Ring
    if (r10 > 0 && r10 <= math.max(size.width, size.height)) {
      final ring10Paint = Paint()
        ..color = (activeRadiusKm == 10
                ? const Color(0xFF00E5FF)
                : const Color(0xFF0F363C))
            .withOpacity(isDark ? 0.30 : 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = activeRadiusKm == 10 ? 1.5 : 0.9;
      canvas.drawCircle(center, r10, ring10Paint);
    }

    // 5 km subtle micro label
    if (r5 > 25) {
      final textPainter5 = TextPainter(
        text: TextSpan(
          text: '5 km',
          style: TextStyle(
            color: (activeRadiusKm == 5
                    ? const Color(0xFF00E5FF)
                    : Colors.white.withOpacity(0.35)),
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter5.paint(canvas, Offset(center.dx + r5 - 24, center.dy - 12));
    }

    // 10 km subtle micro label
    if (r10 > 35 && r10 <= size.width / 2 + 10) {
      final textPainter10 = TextPainter(
        text: TextSpan(
          text: '10 km',
          style: TextStyle(
            color: (activeRadiusKm == 10
                    ? const Color(0xFF00E5FF)
                    : Colors.white.withOpacity(0.35)),
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter10.paint(canvas, Offset(center.dx + r10 - 26, center.dy - 12));
    }

    // 3. Subtle Organic City Arterial Roads (Curved, Natural Paths)
    final mainRoadPaint = Paint()
      ..color = isDark ? const Color(0xFF0D282D) : const Color(0xFFDFD4C2)
      ..strokeWidth = 2.2 * z
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final secondaryRoadPaint = Paint()
      ..color = isDark ? const Color(0xFF092023) : const Color(0xFFE8DECF)
      ..strokeWidth = 1.3 * z
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Curved East-West Highway
    final pathMain = Path()
      ..moveTo(0, size.height * 0.45)
      ..cubicTo(
        size.width * 0.35, size.height * 0.42,
        size.width * 0.65, size.height * 0.52,
        size.width, size.height * 0.38,
      );
    canvas.drawPath(pathMain, mainRoadPaint);

    // Diagonal Corridor
    final pathDiag = Path()
      ..moveTo(size.width * 0.15, size.height)
      ..cubicTo(
        size.width * 0.35, size.height * 0.65,
        size.width * 0.60, size.height * 0.35,
        size.width * 0.85, 0,
      );
    canvas.drawPath(pathDiag, mainRoadPaint);

    // Secondary Cross Avenues
    final pathSec1 = Path()
      ..moveTo(0, size.height * 0.22)
      ..cubicTo(
        size.width * 0.30, size.height * 0.20,
        size.width * 0.50, size.height * 0.26,
        size.width * 0.70, 0,
      );
    canvas.drawPath(pathSec1, secondaryRoadPaint);

    final pathSec2 = Path()
      ..moveTo(size.width * 0.25, 0)
      ..cubicTo(
        size.width * 0.32, size.height * 0.35,
        size.width * 0.48, size.height * 0.70,
        size.width * 0.55, size.height,
      );
    canvas.drawPath(pathSec2, secondaryRoadPaint);

    final pathSec3 = Path()
      ..moveTo(size.width * 0.45, size.height)
      ..cubicTo(
        size.width * 0.68, size.height * 0.80,
        size.width * 0.82, size.height * 0.65,
        size.width, size.height * 0.72,
      );
    canvas.drawPath(pathSec3, secondaryRoadPaint);

    // 4. Subtle District Shading
    final blockPaint = Paint()
      ..color = isDark
          ? const Color(0xFF091C1F).withOpacity(0.5)
          : const Color(0xFFE5DACB).withOpacity(0.5)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(size.width * 0.06, size.height * 0.08,
                size.width * 0.20, size.height * 0.20),
            const Radius.circular(6)),
        blockPaint);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(size.width * 0.42, size.height * 0.10,
                size.width * 0.20, size.height * 0.18),
            const Radius.circular(6)),
        blockPaint);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(size.width * 0.76, size.height * 0.45,
                size.width * 0.18, size.height * 0.20),
            const Radius.circular(6)),
        blockPaint);
  }

  @override
  bool shouldRepaint(covariant _CleanDispatchMapPainter oldDelegate) {
    return oldDelegate.zoom != zoom ||
        oldDelegate.panOffset != panOffset ||
        oldDelegate.isDark != isDark ||
        oldDelegate.activeRadiusKm != activeRadiusKm;
  }
}
