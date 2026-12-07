import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../models/technician_model.dart';
import '../../services/app_localization.dart';
import '../../services/location_service.dart';
import '../../services/technician_service.dart';
import '../../theme/fixora_colors.dart';
import '../../widgets/primary_button.dart';

class ServiceAreaScreen extends StatefulWidget {
  const ServiceAreaScreen({super.key});

  @override
  State<ServiceAreaScreen> createState() => _ServiceAreaScreenState();
}

class _ServiceAreaScreenState extends State<ServiceAreaScreen> {
  TechnicianModel? _technician;
  final _localityController = TextEditingController();
  int _radiusKm = 10;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isDetectingGps = false;
  bool _isSearchingAddress = false;

  final List<int> _radiusPresets = [5, 10, 15, 25];

  double? _currentLat;
  double? _currentLon;
  double? _gpsAccuracyMeters;
  LocationAccessState? _gpsAccessState;
  String? _gpsStatusText;
  List<String> _dynamicSectors = [];
  List<LocationSearchSuggestion> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _loadTechnician();
  }

  @override
  void dispose() {
    _localityController.dispose();
    super.dispose();
  }

  Future<void> _loadTechnician() async {
    setState(() => _isLoading = true);
    final tech = await TechnicianService.getCurrentSession();
    if (!mounted) return;

    final savedLocality = (tech?.serviceAreaLocality ?? '').trim();
    final hasSavedLocation = savedLocality.isNotEmpty &&
        savedLocality.toLowerCase() != 'not set' &&
        tech?.latitude != null &&
        tech?.longitude != null;

    setState(() {
      _technician = tech;
      _radiusKm = tech?.serviceRadiusKm ?? 10;
      if (!_radiusPresets.contains(_radiusKm)) {
        _radiusKm = 10;
      }
      if (hasSavedLocation) {
        _localityController.text = savedLocality;
        _currentLat = tech!.latitude;
        _currentLon = tech.longitude;
        _gpsStatusText = 'Saved primary service location loaded.';
        _dynamicSectors = [savedLocality];
      }
      _isLoading = false;
    });

    if (!hasSavedLocation) {
      await _detectCurrentLocation(isInitialAuto: true);
    } else if (_currentLat != null && _currentLon != null) {
      // Populate real nearby sector suggestions silently without overwriting saved primary location.
      final rev = await LocationService.reverseGeocode(_currentLat!, _currentLon!);
      if (mounted && rev != null) {
        setState(() {
          _dynamicSectors = {
            if (_localityController.text.trim().isNotEmpty)
              _localityController.text.trim(),
            ...rev.sectorSuggestions,
          }.toList();
        });
      }
    }
  }

  Future<void> _detectCurrentLocation({bool isInitialAuto = false}) async {
    if (!mounted) return;
    setState(() {
      _isDetectingGps = true;
      _gpsAccessState = LocationAccessState.loading;
      _gpsStatusText = 'Detecting current location...';
      _searchResults = [];
    });

    final snapshot = await LocationService.resolveCurrentLocationWithAddress();
    if (!mounted) return;

    if (snapshot.hasCoordinates) {
      final lat = snapshot.latitude!;
      final lon = snapshot.longitude!;
      final formatted = snapshot.address?.formattedAddress ??
          '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}';
      final accuracyText = snapshot.accuracyMeters != null
          ? ' (±${snapshot.accuracyMeters!.round()} m)'
          : '';

      setState(() {
        _isDetectingGps = false;
        _gpsAccessState = LocationAccessState.ready;
        _currentLat = lat;
        _currentLon = lon;
        _gpsAccuracyMeters = snapshot.accuracyMeters;
        _localityController.text = formatted;
        _gpsStatusText = snapshot.address != null
            ? 'Current location detected$accuracyText'
            : 'GPS coordinates detected$accuracyText. Address lookup unavailable — you can edit the label manually.';
        _dynamicSectors = {
          formatted,
          ...(snapshot.address?.sectorSuggestions ?? <String>[]),
        }.toList();
      });
    } else {
      setState(() {
        _isDetectingGps = false;
        _gpsAccessState = snapshot.state;
        _gpsStatusText = snapshot.message ??
            (isInitialAuto
                ? 'Unable to detect location automatically. Search or enter your location manually.'
                : 'Unable to detect current location.');
      });
    }
  }

  Future<void> _searchLocation() async {
    final query = _localityController.text.trim();
    if (query.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter at least 2 characters to search a locality or city.'),
        ),
      );
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isSearchingAddress = true);
    final results = await LocationService.searchLocations(query);
    if (!mounted) return;

    setState(() {
      _isSearchingAddress = false;
      _searchResults = results;
    });

    if (results.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No matching places found. Try a broader city or area name.'),
        ),
      );
    }
  }

  Future<void> _selectSectorSuggestion(String sectorLabel) async {
    setState(() {
      _localityController.text = sectorLabel;
      _searchResults = [];
    });
    final matches = await LocationService.searchLocations(sectorLabel);
    if (!mounted) return;
    if (matches.isNotEmpty) {
      setState(() {
        _currentLat = matches.first.latitude;
        _currentLon = matches.first.longitude;
        _gpsStatusText = 'Sector coordinates verified.';
      });
    }
  }

  Future<void> _handleSave() async {
    final locality = _localityController.text.trim();
    if (locality.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: FixoraColors.error,
          content: Text('Please enter or detect your Primary Location first.'),
        ),
      );
      return;
    }

    double? lat = _currentLat;
    double? lon = _currentLon;

    // If provider typed a manual address without running search, attempt forward geocoding first.
    if (lat == null || lon == null) {
      setState(() => _isSaving = true);
      final matches = await LocationService.searchLocations(locality);
      if (matches.isNotEmpty) {
        lat = matches.first.latitude;
        lon = matches.first.longitude;
      }
    }

    if (lat == null || lon == null || lat < -90 || lat > 90 || lon < -180 || lon > 180) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: FixoraColors.error,
            content: Text(
              'Valid GPS coordinates are required. Tap "Use Current Location" or search your city.',
            ),
          ),
        );
      }
      return;
    }

    setState(() => _isSaving = true);
    final res = await TechnicianService.updateServiceArea(
      locality: locality,
      radiusKm: _radiusKm,
      latitude: lat,
      longitude: lon,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (res['success'] == true) {
      final colors = AppColors.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: colors.cardBg,
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: AppColors.success),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Service area & $_radiusKm km radius saved! Dispatch matching updated.',
                  style: TextStyle(color: colors.textPrimary, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: FixoraColors.error,
          content: Text(
            res['message']?.toString() ?? 'Failed to save service area. Please try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final specializationsText = (_technician?.specializations.isNotEmpty == true)
        ? _technician!.specializations.join(', ')
        : 'Not Configured';

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.primaryDarkTeal,
        title: Text('Service Area'.tr(context)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.copperGold),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: colors.copperGold))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TECHNICIAN SERVICE JURISDICTION',
                      style: TextStyle(
                        color: colors.copperGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Service Area Settings',
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'The FIXORA dispatch system matches service requests based on your primary location, specialization, and service radius.',
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (_gpsStatusText != null) _buildGpsStatusBanner(colors),

                    // Primary Location Summary Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: colors.cardGradient,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border, width: 1.2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.location_on,
                                color: colors.copperGold,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Primary Location',
                                      style: TextStyle(
                                        color: colors.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _localityController.text.trim().isNotEmpty
                                          ? _localityController.text.trim()
                                          : 'Detecting location...',
                                      style: TextStyle(
                                        color: colors.textPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    if (_currentLat != null && _currentLon != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 2),
                                        child: Text(
                                          'GPS: ${_currentLat!.toStringAsFixed(4)}, ${_currentLon!.toStringAsFixed(4)}'
                                          '${_gpsAccuracyMeters != null ? ' • ±${_gpsAccuracyMeters!.round()}m' : ''}',
                                          style: TextStyle(
                                            color: colors.textSecondary,
                                            fontSize: 10.5,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _isDetectingGps
                                    ? null
                                    : () => _detectCurrentLocation(),
                                icon: _isDetectingGps
                                    ? SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: colors.copperGold,
                                        ),
                                      )
                                    : Icon(
                                        Icons.my_location_rounded,
                                        size: 16,
                                        color: colors.copperGold,
                                      ),
                                label: Text(
                                  'Use Current',
                                  style: TextStyle(
                                    color: colors.copperGold,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Service Radius',
                                    style: TextStyle(
                                      color: colors.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                  Text(
                                    '$_radiusKm km',
                                    style: TextStyle(
                                      color: colors.copperGold,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Specialization',
                                      style: TextStyle(
                                        color: colors.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                    Text(
                                      specializationsText,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.end,
                                      style: TextStyle(
                                        color: colors.textPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // CHANGE SERVICE RADIUS
                    Text(
                      'CHANGE SERVICE RADIUS',
                      style: TextStyle(
                        color: colors.copperGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: colors.cardGradient,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border, width: 1.2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Select Operational Radius',
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '$_radiusKm km',
                                style: TextStyle(
                                  color: colors.copperGold,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: _radiusPresets.map((r) {
                              final isSel = _radiusKm == r;
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 4.0),
                                  child: InkWell(
                                    onTap: () => setState(() => _radiusKm = r),
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10),
                                      decoration: BoxDecoration(
                                        color: isSel
                                            ? colors.copperGold
                                                .withValues(alpha: 0.14)
                                            : colors.cardBg,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: isSel
                                              ? colors.copperGold
                                              : colors.border,
                                          width: isSel ? 1.5 : 1,
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          '$r km',
                                          style: TextStyle(
                                            color: isSel
                                                ? colors.copperGold
                                                : colors.textSecondary,
                                            fontWeight: isSel
                                                ? FontWeight.w900
                                                : FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // CHANGE LOCATION / SEARCH
                    Text(
                      'CHANGE PRIMARY LOCATION / SECTOR',
                      style: TextStyle(
                        color: colors.copperGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _localityController,
                      style: TextStyle(color: colors.textPrimary),
                      textInputAction: TextInputAction.search,
                      onFieldSubmitted: (_) => _searchLocation(),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search city, locality, or sector...',
                        prefixIcon: Icon(
                          Icons.pin_drop_outlined,
                          color: colors.copperGold,
                        ),
                        suffixIcon: IconButton(
                          tooltip: 'Search address',
                          onPressed:
                              _isSearchingAddress ? null : _searchLocation,
                          icon: _isSearchingAddress
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: colors.copperGold,
                                  ),
                                )
                              : Icon(
                                  Icons.search_rounded,
                                  color: colors.copperGold,
                                ),
                        ),
                      ),
                    ),

                    if (_searchResults.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: colors.cardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colors.border),
                        ),
                        child: Column(
                          children: _searchResults.map((item) {
                            return ListTile(
                              dense: true,
                              leading: Icon(
                                Icons.place_rounded,
                                color: colors.copperGold,
                                size: 18,
                              ),
                              title: Text(
                                item.displayName,
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${item.latitude.toStringAsFixed(4)}, ${item.longitude.toStringAsFixed(4)}',
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                              onTap: () {
                                setState(() {
                                  _localityController.text = item.displayName;
                                  _currentLat = item.latitude;
                                  _currentLon = item.longitude;
                                  _gpsStatusText = 'Selected location verified.';
                                  _searchResults = [];
                                  if (item.details != null) {
                                    _dynamicSectors = {
                                      item.displayName,
                                      ...item.details!.sectorSuggestions,
                                    }.toList();
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ),
                    ],

                    if (_dynamicSectors.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Quick Sector Select:',
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _dynamicSectors.map((sector) {
                          final isSel =
                              _localityController.text.trim() == sector;
                          return ActionChip(
                            backgroundColor: isSel
                                ? FixoraColors.accentSoftFill
                                : colors.cardBg,
                            side: BorderSide(
                              color: isSel ? colors.copperGold : colors.border,
                            ),
                            label: Text(
                              sector,
                              style: TextStyle(
                                color: isSel
                                    ? colors.copperGold
                                    : colors.textSecondary,
                                fontSize: 11.5,
                                fontWeight:
                                    isSel ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            onPressed: () => _selectSectorSuggestion(sector),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 28),

                    PrimaryButton(
                      title: 'Save Service Area & Radius',
                      loading: _isSaving,
                      onPress: _handleSave,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildGpsStatusBanner(AppThemeColors colors) {
    final isWarning = _gpsAccessState == LocationAccessState.serviceDisabled ||
        _gpsAccessState == LocationAccessState.permissionDenied ||
        _gpsAccessState == LocationAccessState.permissionDeniedForever ||
        _gpsAccessState == LocationAccessState.error;

    final tone = isWarning ? AppColors.warning : colors.copperGold;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tone.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          if (_isDetectingGps)
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: tone),
            )
          else
            Icon(
              isWarning
                  ? Icons.location_off_rounded
                  : Icons.gps_fixed_rounded,
              color: tone,
              size: 18,
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _gpsStatusText!,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (_gpsAccessState == LocationAccessState.serviceDisabled)
            TextButton(
              onPressed: LocationService.openLocationSettings,
              child: Text('Enable GPS', style: TextStyle(color: tone)),
            )
          else if (_gpsAccessState ==
              LocationAccessState.permissionDeniedForever)
            TextButton(
              onPressed: LocationService.openAppSettings,
              child: Text('Settings', style: TextStyle(color: tone)),
            )
          else if (_gpsAccessState == LocationAccessState.permissionDenied ||
              _gpsAccessState == LocationAccessState.error)
            TextButton(
              onPressed: () => _detectCurrentLocation(),
              child: Text('Retry', style: TextStyle(color: tone)),
            ),
        ],
      ),
    );
  }
}
