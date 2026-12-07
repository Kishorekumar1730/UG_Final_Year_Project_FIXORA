import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/app_state.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_status_badge.dart';

class LiveTrackingScreen extends StatefulWidget {
  final Booking booking;

  const LiveTrackingScreen({
    super.key,
    required this.booking,
  });

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

enum MapStyle { dark, satellite }

class _LiveTrackingScreenState extends State<LiveTrackingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  final MapController _mapController = MapController();

  LatLng? _myLocation;
  LatLng? _providerLocation;
  String? _locationError;

  StreamSubscription<Position>? _positionStream;
  MapStyle _currentMapStyle = MapStyle.dark;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.18).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _startLiveTracking();
  }

  Future<void> _startLiveTracking() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() => _locationError = 'Location services are disabled.');
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            setState(() => _locationError = 'Location permission denied.');
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(
            () => _locationError = 'Location permissions are permanently denied.',
          );
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _myLocation = LatLng(position.latitude, position.longitude);
        });
      }

      _positionStream = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen((pos) {
        if (mounted) {
          setState(() {
            _myLocation = LatLng(pos.latitude, pos.longitude);
          });
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() => _locationError = 'Unable to acquire GPS signal.');
      }
    }
  }

  Future<void> _callProvider() async {
    final phone = widget.booking.providerPhone;
    if (phone == null || phone.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Technician phone is unavailable yet.')),
      );
      return;
    }
    final clean = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri.parse('tel:$clean');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open phone dialer.')),
      );
    }
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                if (_locationError != null)
                  FixoraEmptyState(
                    icon: Icons.location_off_rounded,
                    title: 'GPS Unavailable',
                    message: _locationError!,
                    actionLabel: 'Retry',
                    onAction: () {
                      setState(() => _locationError = null);
                      _startLiveTracking();
                    },
                  )
                else if (_myLocation == null)
                  const FixoraLoadingIndicator(
                    message: 'Acquiring live GPS telemetry...',
                  )
                else
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _myLocation!,
                      initialZoom: 15.0,
                      backgroundColor: FixoraColors.primaryBackground,
                    ),
                    children: [
                      if (_currentMapStyle == MapStyle.dark)
                        ColorFiltered(
                          colorFilter: const ColorFilter.matrix([
                            -1, 0, 0, 0, 255,
                            0, -1, 0, 0, 255,
                            0, 0, -1, 0, 255,
                            0, 0, 0, 1, 0,
                          ]),
                          child: TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.example.fixora',
                          ),
                        )
                      else
                        TileLayer(
                          urlTemplate:
                              'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                          userAgentPackageName: 'com.example.fixora',
                        ),
                      if (_providerLocation != null)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: [_providerLocation!, _myLocation!],
                              color: FixoraColors.primaryAccent,
                              strokeWidth: 4.0,
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _myLocation!,
                            width: 44,
                            height: 44,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: FixoraColors.primaryAccent
                                    .withValues(alpha: 0.2),
                                border: Border.all(
                                  color: FixoraColors.primaryAccent,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.my_location_rounded,
                                color: FixoraColors.primaryAccent,
                                size: 20,
                              ),
                            ),
                          ),
                          if (_providerLocation != null)
                            Marker(
                              point: _providerLocation!,
                              width: 44,
                              height: 44,
                              child: ScaleTransition(
                                scale: _pulseAnimation,
                                child: Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: FixoraColors.textPrimary,
                                    boxShadow: FixoraSpacing.cardShadow,
                                  ),
                                  child: const Icon(
                                    Icons.directions_car_rounded,
                                    color: Colors.black,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                // Top Overlay App Bar
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPad,
                      MediaQuery.paddingOf(context).top + FixoraSpacing.sm,
                      horizontalPad,
                      FixoraSpacing.lg,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          FixoraColors.primaryBackground.withValues(
                            alpha: 0.88,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    child: Row(
                      children: [
                        FixoraIconButton(
                          icon: Icons.arrow_back_ios_new_rounded,
                          size: 40,
                          iconSize: 18,
                          backgroundColor: FixoraColors.secondaryBackground
                              .withValues(alpha: 0.9),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: FixoraSpacing.sm),
                        Expanded(
                          child: Text(
                            'Live Tracking',
                            style: FixoraTypography.titleLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Map Floating Controls
                if (_myLocation != null)
                  Positioned(
                    right: horizontalPad,
                    bottom: FixoraSpacing.md,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FixoraIconButton(
                          icon: _currentMapStyle == MapStyle.dark
                              ? Icons.satellite_alt_rounded
                              : Icons.map_rounded,
                          iconColor: FixoraColors.primaryAccent,
                          backgroundColor: FixoraColors.secondaryBackground
                              .withValues(alpha: 0.94),
                          tooltip: 'Toggle map style',
                          onPressed: () {
                            setState(() {
                              _currentMapStyle =
                                  _currentMapStyle == MapStyle.dark
                                      ? MapStyle.satellite
                                      : MapStyle.dark;
                            });
                          },
                        ),
                        const SizedBox(height: FixoraSpacing.xs),
                        FixoraIconButton(
                          icon: Icons.my_location_rounded,
                          iconColor: FixoraColors.primaryAccent,
                          backgroundColor: FixoraColors.secondaryBackground
                              .withValues(alpha: 0.94),
                          tooltip: 'Re-center map',
                          onPressed: () =>
                              _mapController.move(_myLocation!, 15.0),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Bottom Telemetry Sheet
          Container(
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              FixoraSpacing.sm,
              horizontalPad,
              FixoraSpacing.lg,
            ),
            decoration: const BoxDecoration(
              color: FixoraColors.secondaryBackground,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(FixoraSpacing.radiusXl),
              ),
              border: Border(
                top: BorderSide(color: FixoraColors.border),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: FixoraColors.border,
                      borderRadius: BorderRadius.circular(
                        FixoraSpacing.radiusPill,
                      ),
                    ),
                  ),
                  const SizedBox(height: FixoraSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Estimated Arrival',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FixoraTypography.caption,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '12 mins',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FixoraTypography.headlineLarge.copyWith(
                                color: FixoraColors.primaryAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: FixoraSpacing.sm),
                      FixoraStatusBadge.fromBookingStatus(
                        widget.booking.status,
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: FixoraSpacing.md),
                    child: Divider(),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: FixoraColors.accentSoftFill,
                          border: Border.all(
                            color: FixoraColors.primaryAccent,
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.engineering_rounded,
                          color: FixoraColors.primaryAccent,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: FixoraSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.booking.providerName ?? 'Specialist',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FixoraTypography.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  color: FixoraColors.warning,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  widget.booking.providerRating?.toString() ??
                                      '5.0',
                                  style: FixoraTypography.caption,
                                ),
                                const SizedBox(width: FixoraSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Service Dispatch Unit',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FixoraTypography.caption,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      FixoraIconButton(
                        icon: Icons.phone_in_talk_rounded,
                        iconColor: FixoraColors.success,
                        isCircular: true,
                        tooltip: 'Call technician',
                        onPressed: _callProvider,
                      ),
                    ],
                  ),
                  const SizedBox(height: FixoraSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(FixoraSpacing.sm),
                    decoration: BoxDecoration(
                      color: FixoraColors.cardBackground,
                      borderRadius: BorderRadius.circular(
                        FixoraSpacing.radiusMd,
                      ),
                      border: Border.all(color: FixoraColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.build_rounded,
                          color: FixoraColors.primaryAccent,
                          size: 18,
                        ),
                        const SizedBox(width: FixoraSpacing.sm),
                        Expanded(
                          child: Text(
                            widget.booking.serviceName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FixoraTypography.bodyMedium.copyWith(
                              color: FixoraColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
