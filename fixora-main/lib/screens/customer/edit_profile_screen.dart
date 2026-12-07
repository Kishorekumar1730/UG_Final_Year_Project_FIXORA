import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/user_model.dart';
import '../../providers/app_state.dart';
import '../../services/api_service.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_input_field.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _locationController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final appState = Provider.of<AppState>(context, listen: false);
    final user = appState.currentUserModel;
    final savedAddress = (user?.location ?? '').trim();
    _nameController = TextEditingController(
      text: user?.fullName.isNotEmpty == true ? user!.fullName : '',
    );
    _emailController = TextEditingController(text: user?.email ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _addressController = TextEditingController(
      text: savedAddress.isNotEmpty ? savedAddress : 'Anna Nagar, Chennai',
    );
    _locationController = TextEditingController(
      text: savedAddress.isNotEmpty ? savedAddress : 'Chennai, Tamil Nadu',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final fullName = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final address = _addressController.text.trim();
    final digits = phone.replaceAll(RegExp(r'[^\d]'), '');

    if (fullName.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: FixoraColors.error,
          content: Text('Full name must be at least 2 characters.'),
        ),
      );
      return;
    }
    if (digits.length < 7 || digits.length > 15) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: FixoraColors.error,
          content: Text('Please enter a valid 7 to 15 digit phone number.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final result = await ApiService().updateCustomerProfile({
      'full_name': fullName,
      'phone_number': phone,
      'default_address': address.isNotEmpty ? address : _locationController.text.trim(),
    });

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: FixoraColors.error,
          content: Text(result.errorMessage ?? 'Failed to update profile.'),
        ),
      );
      return;
    }

    final current = appState.currentUserModel;
    if (current != null) {
      final parts = fullName.split(RegExp(r'\s+'));
      final updatedModel = UserModel(
        uid: current.uid,
        firstName: parts.first,
        lastName: parts.length > 1 ? parts.sublist(1).join(' ') : '',
        email: current.email,
        phone: phone,
        location: address.isNotEmpty ? address : _locationController.text.trim(),
        role: current.role,
        createdAt: current.createdAt,
        updatedAt: DateTime.now(),
      );
      appState.setUserModel(updatedModel);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: FixoraColors.success,
        content: Text(
          'Profile updated successfully!',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: const FixoraAppBar(title: 'Edit Profile'),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            FixoraSpacing.md,
            horizontalPad,
            FixoraSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: FixoraColors.accentSoftFill,
                    border: Border.all(
                      color: FixoraColors.primaryAccent,
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: FixoraColors.primaryAccent,
                    size: 46,
                  ),
                ),
              ),
              const SizedBox(height: FixoraSpacing.lg),
              FixoraCard(
                padding: const EdgeInsets.all(FixoraSpacing.lg),
                borderRadius: FixoraSpacing.radiusXl,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FixoraInputField(
                      controller: _nameController,
                      label: 'Full Name',
                      prefixIcon: Icons.person_outline_rounded,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    FixoraInputField(
                      controller: _emailController,
                      label: 'Email Address',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    FixoraInputField(
                      controller: _phoneController,
                      label: 'Phone Number',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    FixoraInputField(
                      controller: _addressController,
                      label: 'Default Address',
                      prefixIcon: Icons.home_outlined,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    FixoraInputField(
                      controller: _locationController,
                      label: 'City / Location',
                      prefixIcon: Icons.location_on_outlined,
                      textInputAction: TextInputAction.done,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: FixoraSpacing.xl),
              FixoraPrimaryButton(
                label: 'Save Changes',
                icon: Icons.check_rounded,
                isLoading: _isSaving,
                onPressed: _isSaving ? null : _saveProfile,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
