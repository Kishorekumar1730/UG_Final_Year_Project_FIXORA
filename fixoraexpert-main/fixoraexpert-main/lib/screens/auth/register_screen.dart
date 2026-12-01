import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/colors.dart';
import '../../widgets/fixora_logo.dart';
import '../../models/technician_model.dart';
import '../../services/technician_service.dart';
import '../../core/utils/crypto_util.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // Text Controllers
  final _fullNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _serviceLocationController = TextEditingController();
  final _pincodeController = TextEditingController();

  // SERVICE LOCATION States
  String _selectedCountry = 'India';
  String? _selectedState = 'Tamil Nadu';
  String? _selectedCity = 'Chennai';
  int _selectedRadiusKm = 10;
  double _latitude = 13.0827;
  double _longitude = 80.2107;
  bool _isDetectingLocation = false;
  String? _locationStatusMessage;

  // Geographic Data Dictionary (Dependent: Country -> State -> City)
  static const Map<String, Map<String, List<Map<String, dynamic>>>> _geoData = {
    'India': {
      'Tamil Nadu': [
        {'name': 'Chennai', 'lat': 13.0827, 'lng': 80.2707, 'pin': '600001'},
        {'name': 'Coimbatore', 'lat': 11.0168, 'lng': 76.9558, 'pin': '641001'},
        {'name': 'Madurai', 'lat': 9.9252, 'lng': 78.1198, 'pin': '625001'},
        {
          'name': 'Tiruchirappalli',
          'lat': 10.7905,
          'lng': 78.7047,
          'pin': '620001'
        },
        {'name': 'Salem', 'lat': 11.6643, 'lng': 78.1460, 'pin': '636001'},
        {'name': 'Tirunelveli', 'lat': 8.7139, 'lng': 77.7567, 'pin': '627001'},
        {'name': 'Vellore', 'lat': 12.9165, 'lng': 79.1325, 'pin': '632001'},
      ],
      'Karnataka': [
        {'name': 'Bengaluru', 'lat': 12.9716, 'lng': 77.5946, 'pin': '560001'},
        {'name': 'Mysuru', 'lat': 12.2958, 'lng': 76.6394, 'pin': '570001'},
        {'name': 'Mangaluru', 'lat': 12.9141, 'lng': 74.8560, 'pin': '575001'},
        {'name': 'Hubballi', 'lat': 15.3647, 'lng': 75.1240, 'pin': '580020'},
      ],
      'Kerala': [
        {'name': 'Kochi', 'lat': 9.9312, 'lng': 76.2673, 'pin': '682001'},
        {
          'name': 'Thiruvananthapuram',
          'lat': 8.5241,
          'lng': 76.9366,
          'pin': '695001'
        },
        {'name': 'Kozhikode', 'lat': 11.2588, 'lng': 75.7804, 'pin': '673001'},
      ],
      'Andhra Pradesh': [
        {
          'name': 'Visakhapatnam',
          'lat': 17.6868,
          'lng': 83.2185,
          'pin': '530001'
        },
        {'name': 'Vijayawada', 'lat': 16.5062, 'lng': 80.6480, 'pin': '520001'},
        {'name': 'Guntur', 'lat': 16.3067, 'lng': 80.4365, 'pin': '522001'},
      ],
      'Telangana': [
        {'name': 'Hyderabad', 'lat': 17.3850, 'lng': 78.4867, 'pin': '500001'},
        {'name': 'Warangal', 'lat': 17.9689, 'lng': 79.5941, 'pin': '506002'},
      ],
      'Maharashtra': [
        {'name': 'Mumbai', 'lat': 19.0760, 'lng': 72.8777, 'pin': '400001'},
        {'name': 'Pune', 'lat': 18.5204, 'lng': 73.8567, 'pin': '411001'},
        {'name': 'Nagpur', 'lat': 21.1458, 'lng': 79.0882, 'pin': '440001'},
      ],
      'Delhi NCR': [
        {'name': 'New Delhi', 'lat': 28.6139, 'lng': 77.2090, 'pin': '110001'},
        {'name': 'Noida', 'lat': 28.5355, 'lng': 77.3910, 'pin': '201301'},
        {'name': 'Gurugram', 'lat': 28.4595, 'lng': 77.0266, 'pin': '122001'},
      ],
    },
    'United Arab Emirates': {
      'Dubai': [
        {
          'name': 'Downtown Dubai',
          'lat': 25.1972,
          'lng': 55.2744,
          'pin': '00000'
        },
        {'name': 'Deira', 'lat': 25.2697, 'lng': 55.3095, 'pin': '00000'},
      ],
      'Abu Dhabi': [
        {
          'name': 'Abu Dhabi City',
          'lat': 24.4539,
          'lng': 54.3773,
          'pin': '00000'
        },
      ],
    },
    'Singapore': {
      'Central Region': [
        {
          'name': 'Central Area',
          'lat': 1.2804,
          'lng': 103.8510,
          'pin': '018989'
        },
      ],
    },
  };

  final List<int> _radiusOptions = [5, 10, 20, 30];

  // Interactive States
  bool _obscurePassword = true;
  String _password = '';
  String _selectedTrade = 'Electrical';
  String _selectedExperience = 'Master / 8+ Years';
  bool _agreedToTerms = false;
  bool _isLoading = false;
  String? _errorMessage;

  // Document states
  String? _govIdFileName;
  String? _tradeLicenseFileName;
  String? _profilePhotoPath;

  final ImagePicker _picker = ImagePicker();

  final List<String> _specializations = [
    'Electrical',
    'Plumbing',
    'HVAC & AC',
    'Appliance Repair',
    'Other',
  ];

  final List<Map<String, String>> _experienceOptions = [
    {'title': '0–1 Years', 'subtitle': 'Junior Apprentice'},
    {'title': '2–4 Years', 'subtitle': 'Standard Tech'},
    {'title': '5–7 Years', 'subtitle': 'Senior Specialist'},
    {'title': 'Master / 8+ Years', 'subtitle': 'Master Grade (8+ yrs)'},
  ];

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(() {
      setState(() {
        _password = _passwordController.text;
      });
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _serviceLocationController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  Future<void> _pickDocument({required bool isGovId}) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file != null && mounted) {
        setState(() {
          if (isGovId) {
            _govIdFileName = file.name;
          } else {
            _tradeLicenseFileName = file.name;
          }
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick document: $e')),
      );
    }
  }

  Future<void> _captureProfilePhoto() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (photo != null && mounted) {
        setState(() {
          _profilePhotoPath = photo.path;
        });
      }
    } catch (e) {
      // Fallback to gallery if camera is unavailable in test environment
      try {
        final XFile? galleryPhoto = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1024,
          maxHeight: 1024,
          imageQuality: 85,
        );
        if (galleryPhoto != null && mounted) {
          setState(() {
            _profilePhotoPath = galleryPhoto.path;
          });
        }
      } catch (_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to capture photo: $e')),
        );
      }
    }
  }

  bool get _isFormValid {
    final hasName = _fullNameController.text.trim().isNotEmpty;
    final hasPhone = _mobileController.text.trim().length >= 10;
    final hasEmail = _emailController.text.trim().contains('@');
    final hasPassword = _password.length >= 8;
    final hasCountry = _selectedCountry.isNotEmpty;
    final hasState = _selectedState != null && _selectedState!.isNotEmpty;
    final hasCity = _selectedCity != null && _selectedCity!.isNotEmpty;
    final hasServiceLocation =
        _serviceLocationController.text.trim().isNotEmpty;
    final hasPincode = _pincodeController.text.trim().length == 6;
    final hasGovId = _govIdFileName != null;
    final hasLicense = _tradeLicenseFileName != null;
    final hasPhoto = _profilePhotoPath != null;

    return hasName &&
        hasPhone &&
        hasEmail &&
        hasPassword &&
        hasCountry &&
        hasState &&
        hasCity &&
        hasServiceLocation &&
        hasPincode &&
        hasGovId &&
        hasLicense &&
        hasPhoto &&
        _agreedToTerms;
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCountry.isEmpty ||
        _selectedState == null ||
        _selectedCity == null) {
      setState(() {
        _errorMessage =
            'Please complete the Country, State and City selections.';
      });
      return;
    }

    if (_serviceLocationController.text.trim().isEmpty) {
      setState(() {
        _errorMessage =
            'Please enter your specific service location / operational hub.';
      });
      return;
    }

    if (_pincodeController.text.trim().length != 6) {
      setState(() {
        _errorMessage = 'Please enter a valid 6-digit postal pincode.';
      });
      return;
    }

    if (_govIdFileName == null ||
        _tradeLicenseFileName == null ||
        _profilePhotoPath == null) {
      setState(() {
        _errorMessage =
            'Please upload all 3 required verification credentials.';
      });
      return;
    }

    if (!_agreedToTerms) {
      setState(() {
        _errorMessage = 'Please accept the Safety Policy & Terms to proceed.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final serviceAddress = _serviceLocationController.text.trim();
    final newTech = TechnicianModel(
      id: 'TECH-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      displayId: 'FXR-${(1000 + DateTime.now().millisecond).toString()}',
      fullName: _fullNameController.text.trim(),
      mobileNumber: _mobileController.text.trim(),
      email: _emailController.text.trim().toLowerCase(),
      passwordHash: CryptoUtil.hashPassword(_passwordController.text),
      specializations: [_selectedTrade],
      experience: _selectedExperience,
      serviceArea: {
        'country': _selectedCountry,
        'state': _selectedState,
        'city': _selectedCity,
        'serviceAddress': serviceAddress,
        'locality': serviceAddress,
        'pincode': _pincodeController.text.trim(),
        'radiusKm': _selectedRadiusKm,
        'latitude': _latitude,
        'longitude': _longitude,
      },
      latitude: _latitude,
      longitude: _longitude,
      serviceRadiusKm: _selectedRadiusKm,
      documents: {
        'govId': {'name': _govIdFileName, 'status': 'in_review'},
        'tradeLicence': {'name': _tradeLicenseFileName, 'status': 'in_review'},
        'profilePhoto': {'path': _profilePhotoPath, 'status': 'in_review'},
      },
      mobileOtpVerified: true,
      verificationStatus: 'pending',
      createdAt: DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    );

    final res = await TechnicianService.registerTechnician(
      newTech,
      rawPassword: _passwordController.text,
    );

    setState(() {
      _isLoading = false;
    });

    if (!mounted) return;

    if (res['success'] == true) {
      Navigator.of(context)
          .pushReplacementNamed('/verification_pending', arguments: newTech);
    } else {
      setState(() {
        _errorMessage = res['message'] ?? 'Registration failed. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back,
                        color: colors.copperGold, size: 22),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const FixoraLogo(size: 38, withBorder: true),
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: colors.secondaryTeal
                          .withOpacity(colors.isDark ? 0.25 : 0.12),
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: colors.copperGold.withOpacity(0.4)),
                    ),
                    child: Icon(Icons.verified_user_outlined,
                        color: colors.copperGold, size: 18),
                  ),
                ],
              ),
            ),
            Divider(color: colors.border, height: 1),

            // Main Scrollable Form
            Expanded(
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                    horizontal: 18.0, vertical: 14.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: colors.copperGold.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                              color: colors.copperGold.withOpacity(0.6)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.shield_outlined,
                                color: colors.copperGold, size: 12),
                            const SizedBox(width: 5),
                            Text(
                              'FIELD OPERATIVE ENROLLMENT',
                              style: TextStyle(
                                color: colors.copperGold,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Heading & Subtitle
                      Text(
                        'Create Your FIXORA Expert Profile',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: colors.textPrimary,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Create your technician credentials & diagnostic verification profile',
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 18),

                      if (_errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.error.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.error),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline,
                                  color: AppColors.error, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(_errorMessage!,
                                    style: const TextStyle(
                                        color: AppColors.error,
                                        fontSize: 12.5)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // SECTION 1: FULL LEGAL NAME
                      _buildSectionLabel('FULL LEGAL NAME', colors),
                      TextFormField(
                        controller: _fullNameController,
                        style:
                            TextStyle(color: colors.textPrimary, fontSize: 14),
                        decoration: _inputDecoration(
                          hintText: 'e.g. Marcus Vance',
                          icon: Icons.person_outline,
                          colors: colors,
                        ),
                        validator: (val) => val == null || val.trim().isEmpty
                            ? 'Full legal name is required'
                            : null,
                      ),
                      const SizedBox(height: 14),

                      // SECTION 2: MOBILE / DISPATCH NUMBER
                      _buildSectionLabel('MOBILE / DISPATCH NUMBER', colors),
                      TextFormField(
                        controller: _mobileController,
                        keyboardType: TextInputType.phone,
                        style:
                            TextStyle(color: colors.textPrimary, fontSize: 14),
                        decoration: _inputDecoration(
                          hintText: '+91 XXXXX XXXXX',
                          icon: Icons.phone_android_outlined,
                          colors: colors,
                        ),
                        validator: (val) =>
                            val == null || val.trim().length < 10
                                ? 'Enter valid 10-digit mobile number'
                                : null,
                      ),
                      const SizedBox(height: 14),

                      // SECTION 3: PROFESSIONAL EMAIL
                      _buildSectionLabel('PROFESSIONAL EMAIL', colors),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        style:
                            TextStyle(color: colors.textPrimary, fontSize: 14),
                        decoration: _inputDecoration(
                          hintText: 'engineer@fixora.pro',
                          icon: Icons.alternate_email_rounded,
                          colors: colors,
                        ),
                        validator: (val) => val == null || !val.contains('@')
                            ? 'Enter a valid professional email address'
                            : null,
                      ),
                      const SizedBox(height: 14),

                      // SECTION 4: SECURITY KEY / PASSWORD
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSectionLabel('SECURITY KEY / PASSWORD', colors),
                          if (_password.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _password.length >= 8
                                    ? AppColors.success.withOpacity(0.18)
                                    : AppColors.warning.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                _password.length >= 8
                                    ? 'STRONG SECURITY'
                                    : 'MIN. 8 CHARS',
                                style: TextStyle(
                                  color: _password.length >= 8
                                      ? AppColors.success
                                      : AppColors.warning,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        style:
                            TextStyle(color: colors.textPrimary, fontSize: 14),
                        decoration: _inputDecoration(
                          hintText: 'Min. 8 characters',
                          icon: Icons.lock_outline_rounded,
                          colors: colors,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: colors.textSecondary,
                              size: 19,
                            ),
                            onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                        validator: (val) => val == null || val.length < 8
                            ? 'Security key must be at least 8 characters'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // SECTION 5: SERVICE SPECIALIZATION
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSectionLabel('SERVICE SPECIALIZATION', colors),
                          Text(
                            'PRIMARY TRADE: $_selectedTrade',
                            style: TextStyle(
                              color: colors.copperGold,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _specializations.map((trade) {
                          final isSelected = _selectedTrade == trade;
                          return ChoiceChip(
                            label: Text(trade),
                            selected: isSelected,
                            selectedColor: colors.copperGold
                                .withOpacity(colors.isDark ? 0.35 : 0.22),
                            backgroundColor: colors.cardBg,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? colors.copperGold
                                  : colors.textSecondary,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              fontSize: 12,
                            ),
                            side: BorderSide(
                              color: isSelected
                                  ? colors.copperGold
                                  : colors.border,
                              width: isSelected ? 1.4 : 1.0,
                            ),
                            onSelected: (val) {
                              if (val) setState(() => _selectedTrade = trade);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      // SECTION 6: FIELD EXPERIENCE
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSectionLabel('FIELD EXPERIENCE', colors),
                          Text(
                            _experienceOptions.firstWhere((e) =>
                                e['title'] == _selectedExperience)['subtitle']!,
                            style: TextStyle(
                              color: colors.copperGold,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: colors.cardGradient,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          children: _experienceOptions.map((opt) {
                            final title = opt['title']!;
                            final isSel = _selectedExperience == title;
                            return Expanded(
                              child: InkWell(
                                onTap: () =>
                                    setState(() => _selectedExperience = title),
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isSel
                                        ? colors.copperGold.withOpacity(
                                            colors.isDark ? 0.25 : 0.2)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    border: isSel
                                        ? Border.all(
                                            color: colors.copperGold,
                                            width: 1.2)
                                        : null,
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        title.split(' ').first,
                                        style: TextStyle(
                                          color: isSel
                                              ? colors.copperGold
                                              : colors.textPrimary,
                                          fontSize: 11,
                                          fontWeight: isSel
                                              ? FontWeight.bold
                                              : FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        'Yrs',
                                        style: TextStyle(
                                          color: isSel
                                              ? colors.copperGold
                                              : colors.textSecondary,
                                          fontSize: 9.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // SECTION 7: SERVICE LOCATION
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSectionLabel('SERVICE LOCATION', colors),
                          if (_locationStatusMessage != null)
                            Flexible(
                              child: Text(
                                _locationStatusMessage!,
                                style: TextStyle(
                                  color: colors.copperGold,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: colors.cardGradient,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: colors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Country Dropdown
                            _buildFieldSubLabel('1. COUNTRY', colors),
                            DropdownButtonFormField<String>(
                              value: _selectedCountry,
                              style: TextStyle(
                                  color: colors.textPrimary, fontSize: 13.5),
                              dropdownColor: colors.cardBg,
                              icon: Icon(Icons.arrow_drop_down,
                                  color: colors.copperGold),
                              decoration: _inputDecoration(
                                hintText: 'Select Country',
                                icon: Icons.public_outlined,
                                colors: colors,
                              ),
                              items: _geoData.keys.map((country) {
                                String flag = '🇮🇳';
                                if (country == 'United Arab Emirates') {
                                  flag = '🇦🇪';
                                } else if (country == 'Singapore') {
                                  flag = '🇸🇬';
                                }
                                return DropdownMenuItem<String>(
                                  value: country,
                                  child: Row(
                                    children: [
                                      Text(flag,
                                          style: const TextStyle(fontSize: 15)),
                                      const SizedBox(width: 8),
                                      Text(
                                        country,
                                        style: TextStyle(
                                          color: colors.textPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null && val != _selectedCountry) {
                                  setState(() {
                                    _selectedCountry = val;
                                    final states =
                                        _geoData[val]?.keys.toList() ?? [];
                                    _selectedState =
                                        states.isNotEmpty ? states.first : null;
                                    if (_selectedState != null) {
                                      final cities =
                                          _geoData[val]?[_selectedState!] ?? [];
                                      _selectedCity = cities.isNotEmpty
                                          ? cities.first['name'] as String
                                          : null;
                                      if (cities.isNotEmpty) {
                                        _latitude = (cities.first['lat'] as num)
                                            .toDouble();
                                        _longitude =
                                            (cities.first['lng'] as num)
                                                .toDouble();
                                        _pincodeController.text =
                                            cities.first['pin'] as String;
                                      }
                                    } else {
                                      _selectedCity = null;
                                    }
                                  });
                                }
                              },
                              validator: (val) => val == null || val.isEmpty
                                  ? 'Please select a country'
                                  : null,
                            ),
                            const SizedBox(height: 12),

                            // 2. State Dropdown (Dependent on Country)
                            _buildFieldSubLabel('2. STATE', colors),
                            DropdownButtonFormField<String>(
                              value: _selectedState,
                              style: TextStyle(
                                  color: colors.textPrimary, fontSize: 13.5),
                              dropdownColor: colors.cardBg,
                              icon: Icon(Icons.arrow_drop_down,
                                  color: colors.copperGold),
                              decoration: _inputDecoration(
                                hintText: 'Select State',
                                icon: Icons.map_outlined,
                                colors: colors,
                              ),
                              items:
                                  (_geoData[_selectedCountry]?.keys.toList() ??
                                          [])
                                      .map((state) {
                                return DropdownMenuItem<String>(
                                  value: state,
                                  child: Text(
                                    state,
                                    style: TextStyle(
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null && val != _selectedState) {
                                  setState(() {
                                    _selectedState = val;
                                    final cities =
                                        _geoData[_selectedCountry]?[val] ?? [];
                                    _selectedCity = cities.isNotEmpty
                                        ? cities.first['name'] as String
                                        : null;
                                    if (cities.isNotEmpty) {
                                      _latitude = (cities.first['lat'] as num)
                                          .toDouble();
                                      _longitude = (cities.first['lng'] as num)
                                          .toDouble();
                                      _pincodeController.text =
                                          cities.first['pin'] as String;
                                    }
                                  });
                                }
                              },
                              validator: (val) => val == null || val.isEmpty
                                  ? 'Please select a state'
                                  : null,
                            ),
                            const SizedBox(height: 12),

                            // 3. City Dropdown (Dependent on State, disabled if state is null)
                            _buildFieldSubLabel('3. CITY', colors),
                            DropdownButtonFormField<String>(
                              value: _selectedCity,
                              style: TextStyle(
                                color: _selectedState == null
                                    ? colors.textSecondary.withOpacity(0.5)
                                    : colors.textPrimary,
                                fontSize: 13.5,
                              ),
                              dropdownColor: colors.cardBg,
                              icon: Icon(
                                Icons.arrow_drop_down,
                                color: _selectedState == null
                                    ? colors.border
                                    : colors.copperGold,
                              ),
                              decoration: _inputDecoration(
                                hintText: _selectedState == null
                                    ? 'Select State First'
                                    : 'Select City',
                                icon: Icons.location_city_outlined,
                                colors: colors,
                              ),
                              items: (_selectedState != null
                                      ? (_geoData[_selectedCountry]
                                              ?[_selectedState!] ??
                                          [])
                                      : <Map<String, dynamic>>[])
                                  .map((c) {
                                final cityName = c['name'] as String;
                                return DropdownMenuItem<String>(
                                  value: cityName,
                                  child: Text(
                                    cityName,
                                    style: TextStyle(
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: _selectedState == null
                                  ? null
                                  : (val) {
                                      if (val != null) {
                                        setState(() {
                                          _selectedCity = val;
                                          final cityData =
                                              _geoData[_selectedCountry]
                                                      ?[_selectedState!]
                                                  ?.firstWhere(
                                                      (c) => c['name'] == val,
                                                      orElse: () => {});
                                          if (cityData != null &&
                                              cityData.isNotEmpty) {
                                            _latitude = (cityData['lat'] as num)
                                                .toDouble();
                                            _longitude =
                                                (cityData['lng'] as num)
                                                    .toDouble();
                                            if (_pincodeController
                                                    .text.isEmpty ||
                                                _pincodeController
                                                        .text.length !=
                                                    6) {
                                              _pincodeController.text =
                                                  cityData['pin'] as String;
                                            }
                                          }
                                        });
                                      }
                                    },
                              validator: (val) => val == null || val.isEmpty
                                  ? 'Please select a city'
                                  : null,
                            ),
                            const SizedBox(height: 12),

                            // 4. Service Location (Address / Hub) + Use Current Location action
                            _buildFieldSubLabel('4. SERVICE LOCATION', colors),
                            TextFormField(
                              controller: _serviceLocationController,
                              style: TextStyle(
                                  color: colors.textPrimary, fontSize: 13.5),
                              decoration: _inputDecoration(
                                hintText: 'Enter your service location',
                                icon: Icons.pin_drop_outlined,
                                colors: colors,
                                suffixIcon: InkWell(
                                  onTap: _isDetectingLocation
                                      ? null
                                      : _detectAndPickLocation,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 8),
                                    child: _isDetectingLocation
                                        ? SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                      colors.copperGold),
                                            ),
                                          )
                                        : Icon(Icons.my_location_rounded,
                                            color: colors.copperGold, size: 20),
                                  ),
                                ),
                              ),
                              validator: (val) =>
                                  val == null || val.trim().isEmpty
                                      ? 'Service location address is required'
                                      : null,
                            ),
                            const SizedBox(height: 6),

                            // Action: Use Current Location
                            InkWell(
                              onTap: _isDetectingLocation
                                  ? null
                                  : _detectAndPickLocation,
                              borderRadius: BorderRadius.circular(6),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 4, horizontal: 2),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.near_me_outlined,
                                      size: 13,
                                      color: colors.copperGold,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Use Current Location',
                                      style: TextStyle(
                                        color: colors.copperGold,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        decoration: TextDecoration.underline,
                                        decorationColor: colors.copperGold,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        '(GPS Pick)',
                                        style: TextStyle(
                                          color: colors.textSecondary,
                                          fontSize: 10,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // 5. Pincode
                            _buildFieldSubLabel('5. PINCODE', colors),
                            TextFormField(
                              controller: _pincodeController,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              style: TextStyle(
                                  color: colors.textPrimary, fontSize: 13.5),
                              decoration: _inputDecoration(
                                hintText: 'Enter 6-digit pincode',
                                icon: Icons.local_post_office_outlined,
                                colors: colors,
                              ).copyWith(counterText: ''),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Enter 6-digit postal pincode';
                                }
                                if (val.trim().length != 6 ||
                                    int.tryParse(val.trim()) == null) {
                                  return 'Pincode must be exactly 6 numeric digits';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),

                            // 6. Service Radius (Segmented Selector)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildFieldSubLabel(
                                    '6. SERVICE RADIUS', colors),
                                Text(
                                  'Coverage: $_selectedRadiusKm km',
                                  style: TextStyle(
                                    color: colors.copperGold,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 4),
                              decoration: BoxDecoration(
                                color: colors.background,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: colors.border),
                              ),
                              child: Row(
                                children: _radiusOptions.map((radius) {
                                  final isSel = _selectedRadiusKm == radius;
                                  return Expanded(
                                    child: InkWell(
                                      onTap: () => setState(
                                          () => _selectedRadiusKm = radius),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 8),
                                        decoration: BoxDecoration(
                                          color: isSel
                                              ? colors.copperGold.withOpacity(
                                                  colors.isDark ? 0.3 : 0.2)
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: isSel
                                              ? Border.all(
                                                  color: colors.copperGold,
                                                  width: 1.2)
                                              : null,
                                        ),
                                        child: Column(
                                          children: [
                                            Text(
                                              '$radius',
                                              style: TextStyle(
                                                color: isSel
                                                    ? colors.copperGold
                                                    : colors.textPrimary,
                                                fontSize: 12,
                                                fontWeight: isSel
                                                    ? FontWeight.w800
                                                    : FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              'km',
                                              style: TextStyle(
                                                color: isSel
                                                    ? colors.copperGold
                                                    : colors.textSecondary,
                                                fontSize: 9.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // SECTION 8: VERIFICATION CREDENTIALS
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: colors.cardGradient,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: colors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.verified_outlined,
                                    color: colors.copperGold, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  'Verification Credentials',
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Upload valid professional documents to verify your technician profile.',
                              style: TextStyle(
                                  color: colors.textSecondary, fontSize: 11.5),
                            ),
                            const SizedBox(height: 14),

                            // Document 1: Government Official ID
                            _buildDocumentCard(
                              title: 'GOVERNMENT OFFICIAL ID',
                              description: 'Aadhaar, PAN, Driver\'s License',
                              buttonText: 'Upload Document',
                              fileName: _govIdFileName,
                              icon: Icons.badge_outlined,
                              colors: colors,
                              onTap: () => _pickDocument(isGovId: true),
                            ),
                            const SizedBox(height: 10),

                            // Document 2: Skill & Trade License
                            _buildDocumentCard(
                              title: 'SKILL & TRADE LICENSE',
                              description:
                                  'ITI, Vocational, or Current Trade Badge',
                              buttonText: 'Upload License',
                              fileName: _tradeLicenseFileName,
                              icon: Icons.workspace_premium_outlined,
                              colors: colors,
                              onTap: () => _pickDocument(isGovId: false),
                            ),
                            const SizedBox(height: 10),

                            // Document 3: Uniform / Profile Photo
                            _buildDocumentCard(
                              title: 'UNIFORM / PROFILE PHOTO',
                              description:
                                  'Clear headshot wearing FIXORA technician uniform',
                              buttonText: 'Take Photo',
                              fileName: _profilePhotoPath != null
                                  ? 'Captured Photo'
                                  : null,
                              icon: Icons.camera_alt_outlined,
                              colors: colors,
                              onTap: _captureProfilePhoto,
                              previewPath: _profilePhotoPath,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // TERMS & VERIFICATION CHECKBOX
                      InkWell(
                        onTap: () =>
                            setState(() => _agreedToTerms = !_agreedToTerms),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 22,
                                height: 22,
                                child: Checkbox(
                                  value: _agreedToTerms,
                                  activeColor: colors.copperGold,
                                  checkColor: Colors.white,
                                  side: BorderSide(
                                      color: colors.border, width: 1.4),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4)),
                                  onChanged: (val) => setState(
                                      () => _agreedToTerms = val ?? false),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Wrap(
                                  children: [
                                    Text(
                                      'I certify that I provide truthful qualifications and agree to FIXORA\'s ',
                                      style: TextStyle(
                                          color: colors.textSecondary,
                                          fontSize: 11.5,
                                          height: 1.35),
                                    ),
                                    GestureDetector(
                                      onTap: () => Navigator.of(context)
                                          .pushNamed('/terms'),
                                      child: Text(
                                        'Safety Policy',
                                        style: TextStyle(
                                          color: colors.copperGold,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      ', ',
                                      style: TextStyle(
                                          color: colors.textSecondary,
                                          fontSize: 11.5),
                                    ),
                                    GestureDetector(
                                      onTap: () => Navigator.of(context)
                                          .pushNamed('/terms'),
                                      child: Text(
                                        'Service Code of Conduct',
                                        style: TextStyle(
                                          color: colors.copperGold,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      ', and ',
                                      style: TextStyle(
                                          color: colors.textSecondary,
                                          fontSize: 11.5),
                                    ),
                                    GestureDetector(
                                      onTap: () => Navigator.of(context)
                                          .pushNamed('/privacy_policy'),
                                      child: Text(
                                        'Privacy Terms',
                                        style: TextStyle(
                                          color: colors.copperGold,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '.',
                                      style: TextStyle(
                                          color: colors.textSecondary,
                                          fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // PRIMARY CTA: CREATE ACCOUNT
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: (_isFormValid && !_isLoading)
                              ? _handleRegister
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.copperGold,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                colors.copperGold.withOpacity(0.35),
                            disabledForegroundColor:
                                Colors.white.withOpacity(0.4),
                            elevation: _isFormValid ? 4 : 0,
                            shadowColor: colors.copperGold.withOpacity(0.4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white),
                                  ),
                                )
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.person_add_alt_1_outlined,
                                        size: 20),
                                    SizedBox(width: 8),
                                    Text(
                                      'CREATE ACCOUNT',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // LOGIN LINK
                      Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Already a certified Tech? ',
                              style: TextStyle(
                                  color: colors.textSecondary, fontSize: 12.5),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.of(context).pop(),
                              child: Text(
                                'Operator Login',
                                style: TextStyle(
                                  color: colors.copperGold,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String text, AppThemeColors colors) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Text(
        text,
        style: TextStyle(
          color: colors.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _buildFieldSubLabel(String text, AppThemeColors colors) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5.0, left: 2.0),
      child: Text(
        text,
        style: TextStyle(
          color: colors.copperGold,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Future<void> _detectAndPickLocation() async {
    setState(() {
      _isDetectingLocation = true;
      _locationStatusMessage = 'Detecting current GPS coordinates...';
    });

    try {
      // Simulate/Trigger GPS location detection
      await Future.delayed(const Duration(milliseconds: 650));

      if (!mounted) return;

      // Open Map / Location Picker Dialog
      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) {
          final colors = AppColors.of(ctx);
          double tempLat = _latitude;
          double tempLng = _longitude;
          final addrCtrl = TextEditingController(
            text: _serviceLocationController.text.isNotEmpty
                ? _serviceLocationController.text
                : '${_selectedCity ?? 'Chennai'}, Sector Operational Zone',
          );

          return StatefulBuilder(
            builder: (dialogCtx, setDialogState) {
              return AlertDialog(
                backgroundColor: colors.cardBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: colors.border),
                ),
                title: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: colors.copperGold.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.my_location,
                          color: colors.copperGold, size: 18),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Confirm Service Location',
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Detected device GPS coordinates:',
                        style: TextStyle(
                            color: colors.textSecondary, fontSize: 11.5),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: colors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('LATITUDE',
                                    style: TextStyle(
                                        color: colors.textSecondary,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold)),
                                Text(tempLat.toStringAsFixed(4),
                                    style: TextStyle(
                                        color: colors.copperGold,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800)),
                              ],
                            ),
                            Container(
                                width: 1, height: 24, color: colors.border),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('LONGITUDE',
                                    style: TextStyle(
                                        color: colors.textSecondary,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold)),
                                Text(tempLng.toStringAsFixed(4),
                                    style: TextStyle(
                                        color: colors.copperGold,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800)),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.success.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppColors.success),
                              ),
                              child: const Text('GPS LOCKED',
                                  style: TextStyle(
                                      color: AppColors.success,
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Service Hub / Locality Name:',
                        style: TextStyle(
                            color: colors.textSecondary, fontSize: 11.5),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: addrCtrl,
                        style:
                            TextStyle(color: colors.textPrimary, fontSize: 13),
                        decoration: _inputDecoration(
                          hintText: 'e.g. Sector 48, Metro Industrial Area',
                          icon: Icons.place_outlined,
                          colors: colors,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Radius: $_selectedRadiusKm km operational coverage',
                        style: TextStyle(
                            color: colors.copperGold,
                            fontSize: 11,
                            fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text('Cancel',
                        style: TextStyle(color: colors.textSecondary)),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.copperGold,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop({
                        'lat': tempLat,
                        'lng': tempLng,
                        'address': addrCtrl.text.trim(),
                      });
                    },
                    child: const Text('Confirm Location',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
              );
            },
          );
        },
      );

      if (result != null && mounted) {
        setState(() {
          _latitude = result['lat'] as double;
          _longitude = result['lng'] as double;
          final addr = result['address'] as String;
          if (addr.isNotEmpty) {
            _serviceLocationController.text = addr;
          }
          _locationStatusMessage =
              'GPS Confirmed: ${_latitude.toStringAsFixed(3)}, ${_longitude.toStringAsFixed(3)}';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.of(context).cardBg,
            content: Row(
              children: [
                const Icon(Icons.check_circle,
                    color: AppColors.success, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Location locked (${_latitude.toStringAsFixed(3)}, ${_longitude.toStringAsFixed(3)})',
                    style: TextStyle(
                        color: AppColors.of(context).textPrimary, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _locationStatusMessage = 'Location detection cancelled';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDetectingLocation = false;
        });
      }
    }
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData icon,
    required AppThemeColors colors,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle:
          TextStyle(color: colors.textSecondary.withOpacity(0.7), fontSize: 13),
      prefixIcon: Icon(icon, color: colors.copperGold, size: 19),
      suffixIcon: suffixIcon,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      filled: true,
      fillColor: colors.inputBg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.copperGold, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),
    );
  }

  Widget _buildDocumentCard({
    required String title,
    required String description,
    required String buttonText,
    required String? fileName,
    required IconData icon,
    required AppThemeColors colors,
    required VoidCallback onTap,
    String? previewPath,
  }) {
    final isUploaded = fileName != null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              isUploaded ? AppColors.success.withOpacity(0.6) : colors.border,
          width: isUploaded ? 1.2 : 1.0,
        ),
      ),
      child: Row(
        children: [
          if (previewPath != null && File(previewPath).existsSync())
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(previewPath),
                width: 44,
                height: 44,
                fit: BoxFit.cover,
              ),
            )
          else
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color:
                    colors.secondaryTeal.withOpacity(colors.isDark ? 0.2 : 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isUploaded ? Icons.check_circle_outline : icon,
                color: isUploaded ? AppColors.success : colors.copperGold,
                size: 22,
              ),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(color: colors.textSecondary, fontSize: 10.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isUploaded
                            ? AppColors.success
                            : colors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        isUploaded
                            ? 'File Selected: $fileName'
                            : 'No file selected',
                        style: TextStyle(
                          color: isUploaded
                              ? AppColors.success
                              : colors.textSecondary,
                          fontSize: 10,
                          fontWeight:
                              isUploaded ? FontWeight.w700 : FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              side: BorderSide(
                  color: isUploaded ? AppColors.success : colors.copperGold),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              backgroundColor: isUploaded
                  ? AppColors.success.withOpacity(0.08)
                  : colors.copperGold.withOpacity(0.08),
            ),
            child: Text(
              isUploaded ? 'Change' : buttonText,
              style: TextStyle(
                color: isUploaded ? AppColors.success : colors.copperGold,
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
