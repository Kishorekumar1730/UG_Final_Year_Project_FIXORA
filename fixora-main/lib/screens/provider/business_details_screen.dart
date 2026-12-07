import 'package:flutter/material.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_input_field.dart';

class BusinessDetailsScreen extends StatefulWidget {
  const BusinessDetailsScreen({super.key});

  @override
  State<BusinessDetailsScreen> createState() => _BusinessDetailsScreenState();
}

class _BusinessDetailsScreenState extends State<BusinessDetailsScreen> {
  bool isEditing = false;

  final TextEditingController _shopNameController =
      TextEditingController(text: 'Mercer Auto & AC Works');
  final TextEditingController _shopLocationController =
      TextEditingController(text: '123 Industrial Pkwy, Miami, FL');
  final TextEditingController _aadharController =
      TextEditingController(text: '1234 5678 9012');
  final TextEditingController _panController =
      TextEditingController(text: 'ABCDE1234F');

  @override
  void dispose() {
    _shopNameController.dispose();
    _shopLocationController.dispose();
    _aadharController.dispose();
    _panController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: FixoraAppBar(
        title: 'Business Details',
        actions: [
          FixoraIconButton(
            icon: isEditing ? Icons.check_rounded : Icons.edit_rounded,
            size: 40,
            iconSize: 18,
            iconColor: FixoraColors.primaryAccent,
            tooltip: isEditing ? 'Save details' : 'Edit details',
            onPressed: () {
              setState(() {
                if (isEditing) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: FixoraColors.success,
                      content: Text(
                        'Business details updated successfully!',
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
              Text('SHOP INFORMATION', style: FixoraTypography.eyebrow),
              const SizedBox(height: FixoraSpacing.sm),
              FixoraCard(
                padding: const EdgeInsets.all(FixoraSpacing.md),
                child: Column(
                  children: [
                    FixoraInputField(
                      controller: _shopNameController,
                      label: 'Shop Name',
                      prefixIcon: Icons.storefront_rounded,
                      enabled: isEditing,
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    FixoraInputField(
                      controller: _shopLocationController,
                      label: 'Shop Location',
                      prefixIcon: Icons.location_on_outlined,
                      enabled: isEditing,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: FixoraSpacing.xl),
              Text('IDENTITY DOCUMENTS', style: FixoraTypography.eyebrow),
              const SizedBox(height: FixoraSpacing.sm),
              FixoraCard(
                padding: const EdgeInsets.all(FixoraSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FixoraInputField(
                      controller: _aadharController,
                      label: 'Aadhar Card Number',
                      prefixIcon: Icons.badge_outlined,
                      enabled: isEditing,
                    ),
                    const SizedBox(height: FixoraSpacing.sm),
                    _buildDocumentImage(
                      'Aadhar Card Picture',
                      'https://images.unsplash.com/photo-1621360841013-c76831f1e35d?auto=format&fit=crop&w=400&q=80',
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: FixoraSpacing.md),
                      child: Divider(),
                    ),
                    FixoraInputField(
                      controller: _panController,
                      label: 'PAN Card Number',
                      prefixIcon: Icons.credit_card_rounded,
                      enabled: isEditing,
                    ),
                    const SizedBox(height: FixoraSpacing.sm),
                    _buildDocumentImage(
                      'PAN Card Picture',
                      'https://images.unsplash.com/photo-1621360841013-c76831f1e35d?auto=format&fit=crop&w=400&q=80',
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

  Widget _buildDocumentImage(String label, String imageUrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: FixoraTypography.caption),
        const SizedBox(height: FixoraSpacing.xs),
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
              child: Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: FixoraColors.elevatedSurface,
                  border: Border.all(color: FixoraColors.borderSubtle),
                  borderRadius: BorderRadius.circular(FixoraSpacing.radiusMd),
                ),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  color: isEditing
                      ? null
                      : Colors.black.withValues(alpha: 0.35),
                  colorBlendMode: BlendMode.darken,
                  errorBuilder: (_, _, _) => const Center(
                    child: Icon(
                      Icons.badge_outlined,
                      color: FixoraColors.textMuted,
                      size: 40,
                    ),
                  ),
                ),
              ),
            ),
            if (isEditing)
              Positioned(
                bottom: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: FixoraColors.primaryAccent,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
