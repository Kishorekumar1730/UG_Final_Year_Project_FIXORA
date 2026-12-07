import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_input_field.dart';
import 'searching_technician_screen.dart';

class BookServiceScreen extends StatefulWidget {
  final ServiceCategory category;

  const BookServiceScreen({
    super.key,
    required this.category,
  });

  @override
  State<BookServiceScreen> createState() => _BookServiceScreenState();
}

class _BookServiceScreenState extends State<BookServiceScreen> {
  ServiceItem? _selectedItem;
  late TextEditingController _addressController;
  late String _selectedDate;
  String _selectedSlot = '10:00 AM - 12:00 PM';
  String _selectedLocation = 'Anna Nagar, Chennai';
  double? _pickedLat;
  double? _pickedLng;

  final Map<String, double> _locationFees = {
    'Anna Nagar, Chennai': 20.0,
    'T. Nagar, Chennai': 25.0,
    'Adyar, Chennai': 30.0,
    'Velachery, Chennai': 35.0,
  };

  final Map<String, ({double lat, double lng})> _zoneCoords = const {
    'Anna Nagar, Chennai': (lat: 13.0850, lng: 80.2101),
    'T. Nagar, Chennai': (lat: 13.0418, lng: 80.2341),
    'Adyar, Chennai': (lat: 13.0012, lng: 80.2565),
    'Velachery, Chennai': (lat: 12.9756, lng: 80.2207),
  };

  late List<String> _dateOptions;

  final List<String> _slots = [
    '08:00 AM - 10:00 AM',
    '10:00 AM - 12:00 PM',
    '01:00 PM - 03:00 PM',
    '03:00 PM - 05:00 PM',
    '06:00 PM - 08:00 PM',
  ];

  bool _isLoadingLocation = false;
  bool _isBooking = false;

  String _formatDateOption(DateTime dt, {bool isInstant = false}) {
    if (isInstant) return 'Instant Dispatch (Now)';
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  void initState() {
    super.initState();
    final appState = Provider.of<AppState>(context, listen: false);
    final savedLoc = (appState.currentUserModel?.location ?? '').trim();
    _addressController = TextEditingController(
      text: savedLoc.isNotEmpty ? savedLoc : '12, 2nd Avenue, Anna Nagar, Chennai',
    );
    final now = DateTime.now();
    _dateOptions = [
      _formatDateOption(now, isInstant: true),
      _formatDateOption(now.add(const Duration(days: 1))),
      _formatDateOption(now.add(const Duration(days: 2))),
      _formatDateOption(now.add(const Duration(days: 3))),
    ];
    _selectedDate = _dateOptions.first;
    if (widget.category.items.isNotEmpty) {
      _selectedItem = widget.category.items.first;
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _fetchLiveLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied.');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Location permissions are permanently denied.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty && mounted) {
        final place = placemarks.first;
        final newCity =
            place.locality ?? place.subAdministrativeArea ?? 'Unknown City';
        final state = place.administrativeArea ?? '';
        final fullAddress = '${place.street}, $newCity, $state';
        final locationKey = state.isNotEmpty ? '$newCity, $state' : newCity;

        if (!_locationFees.containsKey(locationKey)) {
          _locationFees[locationKey] = 20.0;
        }

        setState(() {
          _selectedLocation = locationKey;
          _addressController.text = fullAddress;
          _pickedLat = position.latitude;
          _pickedLng = position.longitude;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to get location: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  String? _buildScheduledIso() {
    if (_selectedDate.startsWith('Instant')) return null;
    final baseDate = DateTime.tryParse(_selectedDate);
    if (baseDate == null) return null;
    int hour = 10;
    if (_selectedSlot.startsWith('08:')) hour = 8;
    if (_selectedSlot.startsWith('10:')) hour = 10;
    if (_selectedSlot.startsWith('01:')) hour = 13;
    if (_selectedSlot.startsWith('03:')) hour = 15;
    if (_selectedSlot.startsWith('06:')) hour = 18;
    return DateTime.utc(baseDate.year, baseDate.month, baseDate.day, hour, 0)
        .toIso8601String();
  }

  Future<void> _confirmBooking() async {
    if (_selectedItem == null || _isBooking) return;
    final cleanAddress = _addressController.text.trim();
    if (cleanAddress.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: FixoraColors.error,
          content: Text('Please enter a complete pickup address (at least 3 characters).'),
        ),
      );
      return;
    }

    setState(() => _isBooking = true);

    final appState = Provider.of<AppState>(context, listen: false);
    final locationFee = _locationFees[_selectedLocation] ?? 0.0;
    final basePrice = _selectedItem!.basePrice + locationFee;
    final zoneCoord = _zoneCoords[_selectedLocation];
    final isInstant = _selectedDate.startsWith('Instant');

    final result = await appState.createBooking(
      categoryName: widget.category.name,
      serviceName: _selectedItem!.name,
      price: basePrice,
      date: _selectedDate,
      timeSlot: _selectedSlot,
      address: cleanAddress,
      serviceItemId: _selectedItem!.backendId,
      serviceSlug: _selectedItem!.slug,
      bookingType: isInstant ? 'instant' : 'scheduled',
      scheduledTimeIso: isInstant ? null : _buildScheduledIso(),
      latitude: _pickedLat ?? zoneCoord?.lat ?? 13.0850,
      longitude: _pickedLng ?? zoneCoord?.lng ?? 80.2101,
    );

    if (!mounted) return;
    setState(() => _isBooking = false);

    if (result.booking == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: FixoraColors.error,
          content: Text(
            result.errorMessage ?? 'Could not create booking. Please try again.',
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      SmoothPageRoute(
        page: SearchingTechnicianScreen(bookingId: result.booking!.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: FixoraAppBar(
        title: 'Schedule Service',
        subtitle: widget.category.name,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            FixoraSpacing.sm,
            horizontalPad,
            FixoraSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('SELECT SOLUTION', style: FixoraTypography.eyebrow),
              const SizedBox(height: FixoraSpacing.sm),
              ...widget.category.items.map((item) {
                final isSelected = _selectedItem?.id == item.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: FixoraSpacing.sm),
                  child: FixoraCard(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedItem = item);
                    },
                    isSelected: isSelected,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: FixoraTypography.titleMedium.copyWith(
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.description,
                          style: FixoraTypography.bodySmall,
                        ),
                        const SizedBox(height: FixoraSpacing.sm),
                        Row(
                          children: [
                            const Icon(
                              Icons.timer_outlined,
                              color: FixoraColors.primaryAccent,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Duration: ${item.duration}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: FixoraTypography.caption,
                              ),
                            ),
                            const SizedBox(width: FixoraSpacing.sm),
                            Text(
                              appState.formatPrice(item.basePrice),
                              style: FixoraTypography.titleLarge.copyWith(
                                color: FixoraColors.primaryAccent,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: FixoraSpacing.md),
              Text('SERVICE ZONE', style: FixoraTypography.eyebrow),
              const SizedBox(height: FixoraSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: FixoraSpacing.md,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: FixoraColors.inputSurface,
                  borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
                  border: Border.all(color: FixoraColors.border),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedLocation,
                    isExpanded: true,
                    dropdownColor: FixoraColors.elevatedSurface,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: FixoraColors.primaryAccent,
                    ),
                    style: FixoraTypography.bodyLarge,
                    items: _locationFees.keys.map((location) {
                      return DropdownMenuItem<String>(
                        value: location,
                        child: Text(location),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedLocation = value);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: FixoraSpacing.lg),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: FixoraSpacing.sm,
                runSpacing: 4,
                children: [
                  Text('DELIVERY ADDRESS', style: FixoraTypography.eyebrow),
                  GestureDetector(
                    onTap: _isLoadingLocation ? null : _fetchLiveLocation,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isLoadingLocation)
                          const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: FixoraColors.primaryAccent,
                            ),
                          )
                        else
                          const Icon(
                            Icons.my_location_rounded,
                            color: FixoraColors.primaryAccent,
                            size: 14,
                          ),
                        const SizedBox(width: 5),
                        Text(
                          'Use Live Location',
                          style: FixoraTypography.caption.copyWith(
                            color: FixoraColors.primaryAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: FixoraSpacing.xs),
              FixoraInputField(
                controller: _addressController,
                hintText: 'Street address & landmark',
                prefixIcon: Icons.location_on_outlined,
              ),
              const SizedBox(height: FixoraSpacing.lg),
              Text('PREFERRED DATE', style: FixoraTypography.eyebrow),
              const SizedBox(height: FixoraSpacing.xs),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _dateOptions.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: FixoraSpacing.xs),
                  itemBuilder: (context, index) {
                    final date = _dateOptions[index];
                    final isSelected = _selectedDate == date;
                    return _buildChoiceChip(
                      label: date,
                      isSelected: isSelected,
                      onTap: () => setState(() => _selectedDate = date),
                    );
                  },
                ),
              ),
              const SizedBox(height: FixoraSpacing.lg),
              Text('TIME SLOT', style: FixoraTypography.eyebrow),
              const SizedBox(height: FixoraSpacing.xs),
              Wrap(
                spacing: FixoraSpacing.xs,
                runSpacing: FixoraSpacing.xs,
                children: _slots.map((slot) {
                  return _buildChoiceChip(
                    label: slot,
                    isSelected: _selectedSlot == slot,
                    onTap: () => setState(() => _selectedSlot = slot),
                  );
                }).toList(),
              ),
              if (_selectedItem != null) ...[
                const SizedBox(height: FixoraSpacing.xl),
                FixoraCard(
                  gradient: FixoraColors.cardGradient,
                  padding: const EdgeInsets.all(FixoraSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'BILLING SUMMARY',
                        style: FixoraTypography.eyebrow,
                      ),
                      const SizedBox(height: FixoraSpacing.sm),
                      _buildBillRow(
                        'Base Service Cost',
                        appState.formatPrice(_selectedItem!.basePrice),
                      ),
                      const SizedBox(height: 6),
                      _buildBillRow(
                        'Location Fee ($_selectedLocation)',
                        appState.formatPrice(_locationFees[_selectedLocation]!),
                      ),
                      const SizedBox(height: 6),
                      _buildBillRow(
                        'Service Guarantee Fee (5%)',
                        appState.formatPrice(
                          (_selectedItem!.basePrice +
                                  _locationFees[_selectedLocation]!) *
                              0.05,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _buildBillRow(
                        'VAT / Sales Tax (8%)',
                        appState.formatPrice(
                          (_selectedItem!.basePrice +
                                  _locationFees[_selectedLocation]!) *
                              0.08,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: FixoraSpacing.sm,
                        ),
                        child: Divider(),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Grand Total',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FixoraTypography.titleMedium,
                            ),
                          ),
                          const SizedBox(width: FixoraSpacing.sm),
                          Text(
                            appState.formatPrice(
                              (_selectedItem!.basePrice +
                                      _locationFees[_selectedLocation]!) *
                                  1.13,
                            ),
                            style: FixoraTypography.titleLarge.copyWith(
                              color: FixoraColors.primaryAccent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: FixoraSpacing.xl),
              FixoraPrimaryButton(
                label: 'Confirm Appointment',
                icon: Icons.check_circle_outline_rounded,
                isLoading: _isBooking,
                onPressed: _selectedItem == null ? null : _confirmBooking,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChoiceChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(
          horizontal: FixoraSpacing.md,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? FixoraColors.accentSoftFill
              : FixoraColors.cardBackground,
          borderRadius: BorderRadius.circular(FixoraSpacing.radiusPill),
          border: Border.all(
            color: isSelected
                ? FixoraColors.primaryAccent
                : FixoraColors.border,
          ),
        ),
        child: Text(
          label,
          style: FixoraTypography.caption.copyWith(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: isSelected
                ? FixoraColors.primaryAccent
                : FixoraColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildBillRow(String label, String amount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FixoraTypography.bodySmall,
          ),
        ),
        const SizedBox(width: FixoraSpacing.sm),
        Text(
          amount,
          style: FixoraTypography.bodySmall.copyWith(
            color: FixoraColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
