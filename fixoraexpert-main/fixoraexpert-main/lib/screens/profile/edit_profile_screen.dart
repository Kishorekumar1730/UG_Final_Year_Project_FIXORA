import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/colors.dart';
import '../../models/technician_model.dart';
import '../../services/technician_service.dart';
import '../../services/auth_service.dart';
import '../../services/firebase_service.dart';
import '../../services/settings_provider.dart';
import '../../services/app_localization.dart';
import '../../widgets/fixora_logo.dart';
import '../../widgets/technician_avatar.dart';

class EditProfileScreen extends StatefulWidget {
  final TechnicianModel? technician;

  const EditProfileScreen({super.key, this.technician});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _mobileController;
  late TextEditingController _emailController;
  late TextEditingController _localityController;

  String _selectedExperience = 'Experienced / 3-5 Years';
  double _serviceRadius = 10.0;
  List<String> _selectedSpecializations = [];

  TechnicianModel? _technician;
  bool _isFetching = true;
  bool _isSaving = false;
  String? _errorMessage;
  String? _selectedPhotoPath;
  final ImagePicker _picker = ImagePicker();

  final List<String> _experienceOptions = [
    'Junior / 1-3 Years',
    'Experienced / 3-5 Years',
    'Senior / 5-8 Years',
    'Master / 8+ Years',
  ];

  final List<String> _availableTrades = [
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
    _nameController = TextEditingController();
    _mobileController = TextEditingController();
    _emailController = TextEditingController();
    _localityController = TextEditingController();

    // 1. Initial immediate population from passed argument or in-memory session
    final initialTech =
        widget.technician ?? TechnicianService.currentSessionSync;
    if (initialTech != null) {
      _applyTechnicianData(initialTech);
      _isFetching = false;
    }

    // 2. Refresh / verify against Firestore and active session
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTechnicianProfile();
    });
  }

  void _applyTechnicianData(TechnicianModel tech) {
    _technician = tech;
    _nameController.text = tech.fullName;
    _mobileController.text = tech.mobileNumber;
    _emailController.text = tech.email;
    _localityController.text = tech.serviceAreaLocality;

    if (_experienceOptions.contains(tech.experience)) {
      _selectedExperience = tech.experience;
    } else if (tech.experience.isNotEmpty) {
      _selectedExperience = tech.experience;
      if (!_experienceOptions.contains(_selectedExperience)) {
        _experienceOptions.insert(0, _selectedExperience);
      }
    }

    _serviceRadius = tech.serviceRadiusKm.toDouble().clamp(1.0, 30.0);
    _selectedSpecializations = List<String>.from(tech.specializations);

    // Profile photo resolution
    final settings = Provider.of<SettingsProvider>(context, listen: false);

    _selectedPhotoPath = tech.profileImageUrl;

    if (_selectedPhotoPath == null || _selectedPhotoPath!.isEmpty) {
      final profilePhoto = tech.documents['profilePhoto'];

      if (profilePhoto is Map) {
        final path = profilePhoto['path']?.toString();
        final url = profilePhoto['url']?.toString();

        if (path != null && path.isNotEmpty) {
          _selectedPhotoPath = path;
        } else if (url != null && url.isNotEmpty) {
          _selectedPhotoPath = url;
        }
      }
    }

    _selectedPhotoPath ??= settings.customProfileImagePath;
  }

  Future<void> _loadTechnicianProfile() async {
    final hadInitial = _technician != null;
    if (!hadInitial) {
      setState(() => _isFetching = true);
    }

    try {
      // 1. Fetch from Firestore / local session
      TechnicianModel? fetched =
          await TechnicianService.getCurrentSession(forceRemote: true);

      // 2. Fallback to active persistent auth session if needed
      if (fetched == null) {
        final authSession = AuthService.currentSession;
        if (authSession?.userData != null &&
            authSession!.role == 'technician') {
          fetched = TechnicianModel.fromJson(authSession.userData!);
          await TechnicianService.setCurrentSession(fetched);
        } else if (authSession?.userId != null &&
            authSession!.userId.isNotEmpty) {
          fetched =
              await FixoraFirebaseService.getTechnician(authSession.userId);
          if (fetched != null) {
            await TechnicianService.setCurrentSession(fetched);
          }
        }
      }

      // 3. Fallback to Firebase Auth UID if available
      if (fetched == null && FixoraFirebaseService.auth.currentUser != null) {
        final uid = FixoraFirebaseService.auth.currentUser!.uid;
        fetched = await FixoraFirebaseService.getTechnician(uid);
        if (fetched != null) {
          await TechnicianService.setCurrentSession(fetched);
        }
      }

      if (!mounted) return;

      if (fetched != null) {
        setState(() {
          _applyTechnicianData(fetched!);
          _isFetching = false;
          _errorMessage = null;
        });
      } else if (!hadInitial) {
        setState(() {
          _isFetching = false;
          _errorMessage =
              'No active technician profile found. Please log in again.';
        });
      }
    } catch (e) {
      debugPrint('[EditProfileScreen] Error loading profile: $e');
      if (mounted && !hadInitial) {
        setState(() {
          _isFetching = false;
          _errorMessage =
              'Failed to load technician profile from Firestore. Please try again.';
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _localityController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (picked != null && mounted) {
        setState(() {
          _selectedPhotoPath = picked.path;
        });

        final settings = Provider.of<SettingsProvider>(context, listen: false);
        await settings.setProfileImage(picked.path);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.of(context).cardBg,
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.success),
                  const SizedBox(width: 8),
                  Text(
                    'Profile photo selected!',
                    style: TextStyle(color: AppColors.of(context).textPrimary),
                  ),
                ],
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text(
              'Failed to select image: $e',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        );
      }
    }
  }

  void _showPhotoOptions() {
    final colors = AppColors.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Change Profile Photo'.tr(context),
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  Icon(Icons.photo_library_outlined, color: colors.copperGold),
              title: Text('Choose from Gallery'.tr(context),
                  style: TextStyle(color: colors.textPrimary)),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading:
                  Icon(Icons.camera_alt_outlined, color: colors.copperGold),
              title: Text('Take a Photo'.tr(context),
                  style: TextStyle(color: colors.textPrimary)),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedSpecializations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one trade specialization.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final current = _technician ?? await TechnicianService.getCurrentSession();
    if (current == null) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error: No active technician session to update.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return;
    }

    final newArea = Map<String, dynamic>.from(current.serviceArea);
    newArea['locality'] = _localityController.text.trim();
    newArea['radiusKm'] = _serviceRadius.round();

    final newDocs = Map<String, dynamic>.from(current.documents);
    if (_selectedPhotoPath != null) {
      newDocs['profilePhoto'] = {
        'path': _selectedPhotoPath,
        'status': 'approved',
        'updatedAt': DateTime.now().toIso8601String(),
      };
    }

    final updated = current.copyWith(
      fullName: _nameController.text.trim(),
      mobileNumber: _mobileController.text.trim(),
      email: _emailController.text.trim(),
      experience: _selectedExperience,
      specializations: _selectedSpecializations,
      serviceArea: newArea,
      serviceRadiusKm: _serviceRadius.round(),
      documents: newDocs,
      profileImageUrl: _selectedPhotoPath ?? current.profileImageUrl,
    );

    final res = await TechnicianService.updateProfile(updated);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1B5E20),
          content: const Row(
            children: [
              Icon(Icons.check_circle_outline, color: Colors.white),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Profile updated successfully!',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 3),
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text(res['message'] ?? 'Failed to update profile.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final techId = _technician?.displayId.isNotEmpty == true
        ? _technician!.displayId
        : (_technician?.id ?? '');

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.primaryDarkTeal,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.copperGold),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Edit Profile'.tr(context),
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: FixoraLogo(size: 32, withBorder: true),
          ),
        ],
      ),
      body: SafeArea(
        child: _isFetching && _technician == null
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: colors.copperGold),
                    const SizedBox(height: 16),
                    Text(
                      'Loading technician profile...'.tr(context),
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              )
            : _technician == null && _errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              color: colors.copperGold, size: 48),
                          const SizedBox(height: 12),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: colors.textPrimary, fontSize: 15),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: _loadTechnicianProfile,
                            style: ElevatedButton.styleFrom(
                                backgroundColor: colors.copperGold),
                            icon:
                                const Icon(Icons.refresh, color: Colors.white),
                            label: const Text('Retry',
                                style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                  )
                : Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 16),
                      children: [
                        // Avatar & Badge Section
                        Center(
                          child: Column(
                            children: [
                              TechnicianAvatar(
                                size: 92,
                                showEditBadge: true,
                                imagePath: _selectedPhotoPath,
                                onTap: _showPhotoOptions,
                              ),
                              const SizedBox(height: 8),
                              InkWell(
                                onTap: _showPhotoOptions,
                                borderRadius: BorderRadius.circular(8),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  child: Text(
                                    'Change Profile Photo'.tr(context),
                                    style: TextStyle(
                                      color: colors.copperGold,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              if (techId.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'TECH ID: $techId',
                                  style: TextStyle(
                                    color: colors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 1. PERSONAL & CONTACT DETAILS CARD
                        _buildSectionTitle(
                            'PERSONAL DETAILS'.tr(context), colors),
                        _buildCard(
                          colors,
                          children: [
                            _buildTextField(
                              controller: _nameController,
                              label: 'Full Name'.tr(context),
                              icon: Icons.person_outline,
                              colors: colors,
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Please enter your full name';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            _buildTextField(
                              controller: _mobileController,
                              label: 'Mobile Number'.tr(context),
                              icon: Icons.phone_outlined,
                              keyboardType: TextInputType.phone,
                              colors: colors,
                              validator: (v) {
                                if (v == null || v.trim().length < 10) {
                                  return 'Please enter a valid 10-digit mobile number';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            _buildTextField(
                              controller: _emailController,
                              label: 'Email Address'.tr(context),
                              icon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress,
                              colors: colors,
                              validator: (v) {
                                if (v == null || !v.contains('@')) {
                                  return 'Please enter a valid email address';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // 2. EXPERIENCE & SPECIALIZATIONS CARD
                        _buildSectionTitle(
                            'PROFESSIONAL CREDENTIALS'.tr(context), colors),
                        _buildCard(
                          colors,
                          children: [
                            Text(
                              'Experience Level'.tr(context),
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                color: colors.background,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: colors.border),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedExperience,
                                  isExpanded: true,
                                  dropdownColor: colors.cardBg,
                                  icon: Icon(Icons.arrow_drop_down,
                                      color: colors.copperGold),
                                  style: TextStyle(
                                      color: colors.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600),
                                  items: _experienceOptions.map((e) {
                                    return DropdownMenuItem(
                                        value: e, child: Text(e));
                                  }).toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _selectedExperience = val);
                                    }
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'Trade Specializations'.tr(context),
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _availableTrades.map((trade) {
                                final isSelected =
                                    _selectedSpecializations.contains(trade);
                                return FilterChip(
                                  label: Text(trade.tr(context)),
                                  selected: isSelected,
                                  onSelected: (selected) {
                                    setState(() {
                                      if (selected) {
                                        _selectedSpecializations.add(trade);
                                      } else {
                                        _selectedSpecializations.remove(trade);
                                      }
                                    });
                                  },
                                  selectedColor:
                                      colors.copperGold.withOpacity(0.25),
                                  backgroundColor: colors.background,
                                  checkmarkColor: colors.copperGold,
                                  side: BorderSide(
                                    color: isSelected
                                        ? colors.copperGold
                                        : colors.border,
                                    width: 1.2,
                                  ),
                                  labelStyle: TextStyle(
                                    color: isSelected
                                        ? colors.copperGold
                                        : colors.textPrimary,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    fontSize: 12.5,
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // 3. SERVICE AREA & DISPATCH RADIUS
                        _buildSectionTitle(
                            'DISPATCH & SERVICE LOCATION'.tr(context), colors),
                        _buildCard(
                          colors,
                          children: [
                            _buildTextField(
                              controller: _localityController,
                              label: 'Primary Service Locality / Sector'
                                  .tr(context),
                              icon: Icons.location_on_outlined,
                              colors: colors,
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Please enter your service area';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Service Radius'.tr(context),
                                  style: TextStyle(
                                      color: colors.textSecondary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: colors.copperGold.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                    border:
                                        Border.all(color: colors.copperGold),
                                  ),
                                  child: Text(
                                    '${_serviceRadius.round()} km',
                                    style: TextStyle(
                                        color: colors.copperGold,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: _serviceRadius,
                              min: 1.0,
                              max: 30.0,
                              divisions: 29,
                              activeColor: colors.copperGold,
                              inactiveColor: colors.border,
                              onChanged: (val) =>
                                  setState(() => _serviceRadius = val),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('1 km (${"Close vicinity".tr(context)})',
                                    style: TextStyle(
                                        color: colors.textSecondary,
                                        fontSize: 11)),
                                Text(
                                    '30 km (${"Wide metropolitan".tr(context)})',
                                    style: TextStyle(
                                        color: colors.textSecondary,
                                        fontSize: 11)),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),

                        // SAVE BUTTON
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _saveProfile,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colors.copperGold,
                              disabledBackgroundColor:
                                  colors.copperGold.withOpacity(0.5),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 3,
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2.5, color: Colors.white),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.check_circle_outline,
                                          color: Colors.white, size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        'SAVE CHANGES'.tr(context),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, ThemeColors colors) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Container(
            width: 3.5,
            height: 12,
            decoration: BoxDecoration(
              color: colors.copperGold,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            title,
            style: TextStyle(
              color: colors.copperGold,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(ThemeColors colors, {required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(colors.isDark ? 0.25 : 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required ThemeColors colors,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: colors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          style: TextStyle(
              color: colors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600),
          validator: validator,
          decoration: InputDecoration(
            isDense: true,
            prefixIcon: Icon(icon, color: colors.copperGold, size: 20),
            filled: true,
            fillColor: colors.background,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
              borderSide: BorderSide(color: colors.copperGold, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.error),
            ),
          ),
        ),
      ],
    );
  }
}
