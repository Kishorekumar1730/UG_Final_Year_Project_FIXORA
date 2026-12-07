import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_dialogs.dart';
import '../../widgets/fixora_input_field.dart';

class ProviderRegistrationScreen extends StatefulWidget {
  const ProviderRegistrationScreen({super.key});

  @override
  State<ProviderRegistrationScreen> createState() =>
      _ProviderRegistrationScreenState();
}

class _ProviderRegistrationScreenState
    extends State<ProviderRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedCountry;
  String? _selectedPaymentType;
  bool _isUploading = false;
  bool _isGpsEnabled = false;

  final List<String> _selectedSkills = [];

  final Map<String, List<String>> _skillCategories = {
    'Home Appliances': [
      'AC Repair',
      'Fridge Repair',
      'Washing Machine',
      'TV Repair',
      'Electrical',
      'Plumbing',
      'Fan/Mixer/Grinder',
    ],
    'Car/Vehicle': [
      'Puncture',
      'Engine Repair',
      'Oil Change',
      'Auto Electrical',
      'Car AC Repair',
      'Car Wash',
      'Towing',
      'Painting/Denting',
    ],
    'Others': [
      'Mobile Repair',
      'Laptop/PC Repair',
      'Carpentry',
      'Home Painting',
      'CCTV Installation',
      'Pest Control',
      'Cleaning',
    ],
  };

  final Map<String, IconData> _categoryIcons = {
    'Home Appliances': Icons.home_rounded,
    'Car/Vehicle': Icons.directions_car_rounded,
    'Others': Icons.category_rounded,
  };

  final TextEditingController _flatController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();
  final TextEditingController _landmarkController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _pincodeController = TextEditingController();

  final Map<String, XFile?> _selectedDocuments = {};
  final ImagePicker _picker = ImagePicker();

  final List<Map<String, String>> _countries = [
    {'name': 'Global Store', 'flag': '🌍'},
    {'name': 'Afghanistan', 'flag': '🇦🇫'},
    {'name': 'Albania', 'flag': '🇦🇱'},
    {'name': 'Algeria', 'flag': '🇩🇿'},
    {'name': 'Argentina', 'flag': '🇦🇷'},
    {'name': 'Australia', 'flag': '🇦🇺'},
    {'name': 'Austria', 'flag': '🇦🇹'},
    {'name': 'Bangladesh', 'flag': '🇧🇩'},
    {'name': 'Belgium', 'flag': '🇧🇪'},
    {'name': 'Brazil', 'flag': '🇧🇷'},
    {'name': 'Canada', 'flag': '🇨🇦'},
    {'name': 'China', 'flag': '🇨🇳'},
    {'name': 'Colombia', 'flag': '🇨🇴'},
    {'name': 'Denmark', 'flag': '🇩🇰'},
    {'name': 'Egypt', 'flag': '🇪🇬'},
    {'name': 'Finland', 'flag': '🇫🇮'},
    {'name': 'France', 'flag': '🇫🇷'},
    {'name': 'Germany', 'flag': '🇩🇪'},
    {'name': 'Ghana', 'flag': '🇬🇭'},
    {'name': 'Greece', 'flag': '🇬🇷'},
    {'name': 'India', 'flag': '🇮🇳'},
    {'name': 'Indonesia', 'flag': '🇮🇩'},
    {'name': 'Iran', 'flag': '🇮🇷'},
    {'name': 'Iraq', 'flag': '🇮🇶'},
    {'name': 'Ireland', 'flag': '🇮🇪'},
    {'name': 'Israel', 'flag': '🇮🇱'},
    {'name': 'Italy', 'flag': '🇮🇹'},
    {'name': 'Japan', 'flag': '🇯🇵'},
    {'name': 'Kenya', 'flag': '🇰🇪'},
    {'name': 'Kuwait', 'flag': '🇰🇼'},
    {'name': 'Malaysia', 'flag': '🇲🇾'},
    {'name': 'Mexico', 'flag': '🇲🇽'},
    {'name': 'Nepal', 'flag': '🇳🇵'},
    {'name': 'Netherlands', 'flag': '🇳🇱'},
    {'name': 'New Zealand', 'flag': '🇳🇿'},
    {'name': 'Nigeria', 'flag': '🇳🇬'},
    {'name': 'Norway', 'flag': '🇳🇴'},
    {'name': 'Pakistan', 'flag': '🇵🇰'},
    {'name': 'Philippines', 'flag': '🇵🇭'},
    {'name': 'Poland', 'flag': '🇵🇱'},
  ];

  @override
  void dispose() {
    _flatController.dispose();
    _areaController.dispose();
    _landmarkController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  Future<void> _pickDocument(String label, ImageSource source) async {
    try {
      final image = await _picker.pickImage(source: source);
      if (image != null && mounted) {
        setState(() => _selectedDocuments[label] = image);
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  Future<void> _getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location services are disabled.')),
        );
      }
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permissions are denied')),
          );
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permissions are permanently denied.'),
          ),
        );
      }
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fetching GPS Location...')),
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high),
      );
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty && mounted) {
        final place = placemarks[0];
        setState(() {
          _areaController.text = [place.street, place.subLocality]
              .where((e) => e != null && e.isNotEmpty)
              .join(', ');
          _cityController.text = place.locality ?? '';
          _stateController.text = place.administrativeArea ?? '';
          _pincodeController.text = place.postalCode ?? '';

          final countryName = place.country;
          if (countryName != null &&
              _countries.any((c) => c['name'] == countryName)) {
            _selectedCountry = countryName;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location fetched successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to get location: $e')),
        );
      }
    }
  }

  void _submitRegistration() {
    const requiredDocs = [
      'ID Proof*',
      'Aadhar Card Photo*',
      'PAN Card Photo*',
      'GST Bill*',
      'Shop Location GPS Photo*',
      'Shop Ownership Certificate*',
      'Shop Photo*',
    ];

    final hasAllDocs = requiredDocs.every(
      (doc) =>
          _selectedDocuments.containsKey(doc) &&
          _selectedDocuments[doc] != null,
    );

    if (_formKey.currentState!.validate() &&
        _selectedCountry != null &&
        hasAllDocs) {
      setState(() => _isUploading = true);

      Future.delayed(const Duration(seconds: 2), () {
        if (!mounted) return;
        final appState = Provider.of<AppState>(context, listen: false);
        appState.setProviderRegistrationComplete(true);
        Navigator.of(context).pop();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: FixoraColors.success,
            content: Text(
              'Registration Approved! Welcome to Fixora.',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      });
    } else if (!hasAllDocs) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: FixoraColors.error,
          content: Text(
            'Please upload all mandatory documents (including Shop Ownership Certificate).',
          ),
        ),
      );
    } else if (_selectedCountry == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: FixoraColors.error,
          content: Text('Please select a Country'),
        ),
      );
    }
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.isEmpty) return 'This field is required';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: const FixoraAppBar(title: 'Partner Registration'),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: FixoraColors.subtleAmbientRadial,
            ),
          ),
          SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                FixoraSpacing.sm,
                horizontalPad,
                FixoraSpacing.xl,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const FixoraPageHeader(
                      eyebrow: 'PARTNER ONBOARDING',
                      title: 'Almost there!',
                      subtitle:
                          'Complete your shop details, verified documents, and bank settlement info.',
                    ),
                    const SizedBox(height: FixoraSpacing.lg),
                    FixoraCard(
                      padding: const EdgeInsets.all(FixoraSpacing.md),
                      child: Column(
                        children: [
                          FixoraInputField(
                            label: 'Shop name',
                            hintText: 'Enter workshop or agency name',
                            prefixIcon: Icons.storefront_rounded,
                            validator: _requiredValidator,
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          FixoraInputField(
                            label: 'Phone number',
                            hintText: 'Enter contact number',
                            prefixIcon: Icons.phone_rounded,
                            keyboardType: TextInputType.phone,
                            validator: _requiredValidator,
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          FixoraInputField(
                            label: 'E-mail',
                            hintText: 'Enter business email',
                            prefixIcon: Icons.email_rounded,
                            keyboardType: TextInputType.emailAddress,
                            validator: _requiredValidator,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: FixoraSpacing.lg),

                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: FixoraSpacing.sm,
                      runSpacing: 4,
                      children: [
                        Text('SHOP ADDRESS', style: FixoraTypography.eyebrow),
                        GestureDetector(
                          onTap: _getCurrentLocation,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.my_location_rounded,
                                color: FixoraColors.primaryAccent,
                                size: 15,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Get GPS Location',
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
                    const SizedBox(height: FixoraSpacing.sm),
                    FixoraCard(
                      padding: const EdgeInsets.all(FixoraSpacing.md),
                      child: Column(
                        children: [
                          FixoraInputField(
                            controller: _flatController,
                            label: 'Building / Flat / Shop No.*',
                            prefixIcon: Icons.business_rounded,
                            validator: _requiredValidator,
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          FixoraInputField(
                            controller: _areaController,
                            label: 'Area / Street*',
                            prefixIcon: Icons.map_rounded,
                            validator: _requiredValidator,
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          FixoraInputField(
                            controller: _landmarkController,
                            label: 'Landmark*',
                            hintText: 'E.g. near Apollo Hospital',
                            prefixIcon: Icons.location_searching_rounded,
                            validator: _requiredValidator,
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          if (MediaQuery.sizeOf(context).width >= 420) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: FixoraInputField(
                                    controller: _cityController,
                                    label: 'Town / City',
                                    validator: _requiredValidator,
                                  ),
                                ),
                                const SizedBox(width: FixoraSpacing.sm),
                                Expanded(
                                  child: FixoraInputField(
                                    controller: _stateController,
                                    label: 'State',
                                    validator: _requiredValidator,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: FixoraSpacing.md),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: FixoraInputField(
                                    controller: _pincodeController,
                                    label: 'Pincode',
                                    keyboardType: TextInputType.number,
                                    validator: _requiredValidator,
                                  ),
                                ),
                                const SizedBox(width: FixoraSpacing.sm),
                                Expanded(
                                  child: _buildCountrySelector(),
                                ),
                              ],
                            ),
                          ] else ...[
                            FixoraInputField(
                              controller: _cityController,
                              label: 'Town / City',
                              validator: _requiredValidator,
                            ),
                            const SizedBox(height: FixoraSpacing.md),
                            FixoraInputField(
                              controller: _stateController,
                              label: 'State',
                              validator: _requiredValidator,
                            ),
                            const SizedBox(height: FixoraSpacing.md),
                            FixoraInputField(
                              controller: _pincodeController,
                              label: 'Pincode',
                              keyboardType: TextInputType.number,
                              validator: _requiredValidator,
                            ),
                            const SizedBox(height: FixoraSpacing.md),
                            _buildCountrySelector(),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: FixoraSpacing.lg),

                    Text(
                      'PROFESSIONAL SKILLS & GPS',
                      style: FixoraTypography.eyebrow,
                    ),
                    const SizedBox(height: FixoraSpacing.sm),
                    Row(
                      children: _skillCategories.keys.map((category) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: FixoraCard(
                              onTap: () => _showSkillSelectionSheet(category),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: FixoraSpacing.sm,
                              ),
                              borderRadius: FixoraSpacing.radiusMd,
                              child: Column(
                                children: [
                                  Icon(
                                    _categoryIcons[category],
                                    color: FixoraColors.primaryAccent,
                                    size: 24,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    category.split(' ')[0],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FixoraTypography.caption.copyWith(
                                      color: FixoraColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    if (_selectedSkills.isNotEmpty) ...[
                      const SizedBox(height: FixoraSpacing.sm),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _selectedSkills.map((skill) {
                          return Chip(
                            label: Text(
                              skill,
                              style: FixoraTypography.caption.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: FixoraColors.primaryAccent,
                            side: BorderSide.none,
                            deleteIcon: const Icon(
                              Icons.close,
                              size: 15,
                              color: Colors.white,
                            ),
                            onDeleted: () =>
                                setState(() => _selectedSkills.remove(skill)),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: FixoraSpacing.sm),
                    FixoraCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: FixoraSpacing.md,
                        vertical: FixoraSpacing.xs,
                      ),
                      borderRadius: FixoraSpacing.radiusMd,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.gps_fixed_rounded,
                            color: FixoraColors.primaryAccent,
                            size: 20,
                          ),
                          const SizedBox(width: FixoraSpacing.sm),
                          Expanded(
                            child: Text(
                              'Enable GPS Live Tracking',
                              style: FixoraTypography.titleMedium.copyWith(
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          Switch(
                            value: _isGpsEnabled,
                            onChanged: (val) =>
                                setState(() => _isGpsEnabled = val),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: FixoraSpacing.lg),

                    Text(
                      'MANDATORY DOCUMENTS',
                      style: FixoraTypography.eyebrow,
                    ),
                    const SizedBox(height: FixoraSpacing.sm),
                    ...[
                      'ID Proof*',
                      'Aadhar Card Photo*',
                      'PAN Card Photo*',
                      'GST Bill*',
                      'Shop Location GPS Photo*',
                      'Shop Ownership Certificate*',
                      'Shop Photo*',
                    ].map(_buildDocumentUploadField),
                    const SizedBox(height: FixoraSpacing.lg),

                    Text('PAYMENT DETAILS', style: FixoraTypography.eyebrow),
                    const SizedBox(height: FixoraSpacing.sm),
                    FixoraCard(
                      padding: const EdgeInsets.all(FixoraSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Payment type',
                            style: FixoraTypography.labelMedium.copyWith(
                              color: FixoraColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: FixoraSpacing.xs),
                          Container(
                            height: FixoraSpacing.inputHeight,
                            padding: const EdgeInsets.symmetric(
                              horizontal: FixoraSpacing.md,
                            ),
                            decoration: BoxDecoration(
                              color: FixoraColors.inputSurface,
                              borderRadius: BorderRadius.circular(
                                FixoraSpacing.radiusMd,
                              ),
                              border: Border.all(color: FixoraColors.border),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                isExpanded: true,
                                dropdownColor: FixoraColors.elevatedSurface,
                                value: _selectedPaymentType,
                                hint: Text(
                                  'Select Payment Type',
                                  style: FixoraTypography.bodySmall,
                                ),
                                icon: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: FixoraColors.primaryAccent,
                                ),
                                items: ['Bank Transfer', 'UPI', 'PayPal']
                                    .map((type) {
                                  return DropdownMenuItem<String>(
                                    value: type,
                                    child: Text(
                                      type,
                                      style: FixoraTypography.bodyLarge,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) =>
                                    setState(() => _selectedPaymentType = val),
                              ),
                            ),
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          FixoraInputField(
                            label: 'Account Holder Name',
                            hintText: 'Enter account holder name',
                            prefixIcon: Icons.person_outline_rounded,
                            validator: _requiredValidator,
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          FixoraInputField(
                            label: 'Bank Name',
                            hintText: 'Enter bank name',
                            prefixIcon: Icons.account_balance_rounded,
                            validator: _requiredValidator,
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          FixoraInputField(
                            label: 'Account Number',
                            hintText: 'Enter account number',
                            prefixIcon: Icons.numbers_rounded,
                            keyboardType: TextInputType.number,
                            validator: _requiredValidator,
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          FixoraInputField(
                            label: 'IFSC Code',
                            hintText: 'Enter IFSC code',
                            prefixIcon: Icons.account_balance_wallet_outlined,
                            validator: _requiredValidator,
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          const FixoraInputField(
                            label: 'UPI ID (Optional)',
                            hintText: 'Enter UPI ID (e.g. yourname@upi)',
                            prefixIcon: Icons.payment_rounded,
                          ),
                          const SizedBox(height: FixoraSpacing.md),
                          FixoraInputField(
                            label: 'PAN Card No',
                            hintText: 'Enter PAN card number',
                            prefixIcon: Icons.badge_outlined,
                            validator: _requiredValidator,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: FixoraSpacing.xl),
                    FixoraPrimaryButton(
                      label: 'Submit Registration',
                      icon: Icons.verified_user_rounded,
                      isLoading: _isUploading,
                      onPressed: _isUploading ? null : _submitRegistration,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountrySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Country/Region',
          style: FixoraTypography.labelMedium.copyWith(
            color: FixoraColors.textSecondary,
          ),
        ),
        const SizedBox(height: FixoraSpacing.xs),
        Container(
          height: FixoraSpacing.inputHeight,
          padding: const EdgeInsets.symmetric(horizontal: FixoraSpacing.sm),
          decoration: BoxDecoration(
            color: FixoraColors.inputSurface,
            borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
            border: Border.all(color: FixoraColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              dropdownColor: FixoraColors.elevatedSurface,
              value: _selectedCountry,
              hint: Text('Select', style: FixoraTypography.bodySmall),
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: FixoraColors.primaryAccent,
              ),
              items: _countries.map((country) {
                return DropdownMenuItem<String>(
                  value: country['name'],
                  child: Row(
                    children: [
                      Text(
                        country['flag']!,
                        style: const TextStyle(fontSize: 15),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          country['name']!,
                          overflow: TextOverflow.ellipsis,
                          style: FixoraTypography.bodySmall.copyWith(
                            color: FixoraColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (val) => setState(() => _selectedCountry = val),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentUploadField(String label) {
    final file = _selectedDocuments[label];
    return Padding(
      padding: const EdgeInsets.only(bottom: FixoraSpacing.sm),
      child: FixoraCard(
        borderColor: file != null
            ? FixoraColors.success.withValues(alpha: 0.45)
            : FixoraColors.border,
        padding: const EdgeInsets.symmetric(
          horizontal: FixoraSpacing.md,
          vertical: FixoraSpacing.sm,
        ),
        borderRadius: FixoraSpacing.radiusMd,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: FixoraTypography.labelMedium.copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    file?.name ?? 'Upload photo',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FixoraTypography.caption.copyWith(
                      color: file != null
                          ? FixoraColors.success
                          : FixoraColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: FixoraSpacing.xs),
            FixoraIconButton(
              icon: Icons.photo_library_rounded,
              size: 38,
              iconSize: 18,
              iconColor: FixoraColors.primaryAccent,
              tooltip: 'Pick from gallery',
              onPressed: () => _pickDocument(label, ImageSource.gallery),
            ),
            const SizedBox(width: FixoraSpacing.xs),
            FixoraIconButton(
              icon: Icons.camera_alt_rounded,
              size: 38,
              iconSize: 18,
              iconColor: FixoraColors.primaryAccent,
              tooltip: 'Capture with camera',
              onPressed: () => _pickDocument(label, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
  }

  void _showSkillSelectionSheet(String category) {
    FixoraBottomSheet.show(
      context: context,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                FixoraSpacing.lg,
                0,
                FixoraSpacing.lg,
                FixoraSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        _categoryIcons[category],
                        color: FixoraColors.primaryAccent,
                        size: 26,
                      ),
                      const SizedBox(width: FixoraSpacing.sm),
                      Text(category, style: FixoraTypography.titleLarge),
                    ],
                  ),
                  const SizedBox(height: FixoraSpacing.md),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _skillCategories[category]!.map((skill) {
                      final isSelected = _selectedSkills.contains(skill);
                      return ChoiceChip(
                        label: Text(
                          skill,
                          style: FixoraTypography.caption.copyWith(
                            color: isSelected
                                ? Colors.white
                                : FixoraColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: FixoraColors.primaryAccent,
                        backgroundColor: FixoraColors.elevatedSurface,
                        side: BorderSide(
                          color: isSelected
                              ? FixoraColors.primaryAccent
                              : FixoraColors.border,
                        ),
                        onSelected: (selected) {
                          setSheetState(() {
                            if (selected) {
                              _selectedSkills.add(skill);
                            } else {
                              _selectedSkills.remove(skill);
                            }
                          });
                          setState(() {});
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: FixoraSpacing.lg),
                  FixoraPrimaryButton(
                    label: 'Done',
                    onPressed: () => Navigator.pop(sheetCtx),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
