import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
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
  bool isEditing = false;
  XFile? _pickedProfilePhoto;
  final ImagePicker _picker = ImagePicker();

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _experienceController;
  late TextEditingController _bioController;

  @override
  void initState() {
    super.initState();
    final appState = Provider.of<AppState>(context, listen: false);
    final user = appState.currentUserModel;
    _nameController =
        TextEditingController(text: user?.fullName ?? 'Alex Mercer');
    _phoneController =
        TextEditingController(text: user?.phone ?? '+1 (555) 987-6543');
    _emailController =
        TextEditingController(text: user?.email ?? 'alex.mercer@example.com');
    _experienceController = TextEditingController(text: '5 Years');
    _bioController = TextEditingController(
      text: 'Certified technician specializing in AC and Auto repair.',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _experienceController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: FixoraAppBar(
        title: 'Edit Profile',
        actions: [
          FixoraIconButton(
            icon: isEditing ? Icons.check_rounded : Icons.edit_rounded,
            size: 40,
            iconSize: 18,
            iconColor: FixoraColors.primaryAccent,
            tooltip: isEditing ? 'Save profile' : 'Edit profile',
            onPressed: () {
              setState(() {
                if (isEditing) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: FixoraColors.success,
                      content: Text(
                        'Profile details updated successfully!',
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }
                isEditing = !isEditing;
              });
            },
          ),
        ],
      ),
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
                child: InkWell(
                  onTap: isEditing
                      ? () async {
                          try {
                            final image = await _picker.pickImage(
                              source: ImageSource.gallery,
                            );
                            if (image != null && mounted) {
                              setState(() => _pickedProfilePhoto = image);
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: FixoraColors.error,
                                  content: Text('Failed to open gallery: $e'),
                                ),
                              );
                            }
                          }
                        }
                      : null,
                  borderRadius: BorderRadius.circular(50),
                  child: Stack(
                    children: [
                      Container(
                        height: 98,
                        width: 98,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: FixoraColors.elevatedSurface,
                          border: Border.all(
                            color: _pickedProfilePhoto != null
                                ? FixoraColors.success
                                : FixoraColors.primaryAccent,
                            width: 2,
                          ),
                        ),
                        child: ClipOval(
                          child: _pickedProfilePhoto != null
                              ? Image.file(
                                  File(_pickedProfilePhoto!.path),
                                  fit: BoxFit.cover,
                                )
                              : Image.network(
                                  'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=300&q=80',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.engineering_rounded,
                                    color: FixoraColors.primaryAccent,
                                    size: 42,
                                  ),
                                ),
                        ),
                      ),
                      if (isEditing)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: FixoraColors.primaryAccent,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              color: Colors.white,
                              size: 15,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: FixoraSpacing.lg),
              Text('PERSONAL INFORMATION', style: FixoraTypography.eyebrow),
              const SizedBox(height: FixoraSpacing.sm),
              FixoraCard(
                padding: const EdgeInsets.all(FixoraSpacing.md),
                child: Column(
                  children: [
                    FixoraInputField(
                      controller: _nameController,
                      label: 'Full Name',
                      prefixIcon: Icons.person_outline_rounded,
                      enabled: isEditing,
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    FixoraInputField(
                      controller: _phoneController,
                      label: 'Phone Number',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      enabled: isEditing,
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    FixoraInputField(
                      controller: _emailController,
                      label: 'Email Address',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      enabled: isEditing,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: FixoraSpacing.xl),
              Text(
                'PROFESSIONAL BACKGROUND',
                style: FixoraTypography.eyebrow,
              ),
              const SizedBox(height: FixoraSpacing.sm),
              FixoraCard(
                padding: const EdgeInsets.all(FixoraSpacing.md),
                child: Column(
                  children: [
                    FixoraInputField(
                      controller: _experienceController,
                      label: 'Years of Experience',
                      prefixIcon: Icons.work_history_outlined,
                      enabled: isEditing,
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    FixoraInputField(
                      controller: _bioController,
                      label: 'Short Bio',
                      maxLines: 3,
                      enabled: isEditing,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
