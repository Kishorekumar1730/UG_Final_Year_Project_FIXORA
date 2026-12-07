import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../providers/app_state.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_dialogs.dart';
import '../../widgets/fixora_input_field.dart';
import 'book_service_screen.dart';
import 'custom_request_success_screen.dart';

class ProblemDescriptionScreen extends StatefulWidget {
  final ServiceCategory category;

  const ProblemDescriptionScreen({
    super.key,
    required this.category,
  });

  @override
  State<ProblemDescriptionScreen> createState() =>
      _ProblemDescriptionScreenState();
}

class _ProblemDescriptionScreenState extends State<ProblemDescriptionScreen> {
  final TextEditingController _productNameController = TextEditingController();
  final TextEditingController _problemStatementController =
      TextEditingController();

  bool _isRecording = false;
  bool _speechEnabled = false;
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();
  final SpeechToText _speechToText = SpeechToText();

  @override
  void initState() {
    super.initState();
    _initSpeech();
    if (widget.category.items.isNotEmpty) {
      _productNameController.text = widget.category.items.first.name;
    }
  }

  Future<void> _initSpeech() async {
    _speechEnabled = await _speechToText.initialize();
    if (mounted) setState(() {});
  }

  Future<void> _startListening() async {
    await _speechToText.listen(onResult: _onSpeechResult);
    if (mounted) setState(() => _isRecording = true);
  }

  Future<void> _stopListening() async {
    await _speechToText.stop();
    if (mounted) setState(() => _isRecording = false);
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    setState(() {
      _problemStatementController.text = result.recognizedWords;
    });
  }

  @override
  void dispose() {
    _productNameController.dispose();
    _problemStatementController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    await FixoraBottomSheet.show(
      context: context,
      builder: (sheetCtx) => Padding(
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
            Text('Attach Photo', style: FixoraTypography.titleLarge),
            const SizedBox(height: FixoraSpacing.sm),
            FixoraCard(
              onTap: () async {
                Navigator.pop(sheetCtx);
                try {
                  final pickedFile = await _picker.pickImage(
                    source: ImageSource.camera,
                  );
                  if (pickedFile != null && mounted) {
                    setState(() => _imageFile = File(pickedFile.path));
                  }
                } catch (e) {
                  debugPrint('Error picking camera: $e');
                }
              },
              child: Row(
                children: [
                  const Icon(
                    Icons.camera_alt_rounded,
                    color: FixoraColors.primaryAccent,
                  ),
                  const SizedBox(width: FixoraSpacing.md),
                  Text('Take Photo', style: FixoraTypography.titleMedium),
                ],
              ),
            ),
            const SizedBox(height: FixoraSpacing.sm),
            FixoraCard(
              onTap: () async {
                Navigator.pop(sheetCtx);
                try {
                  final pickedFile = await _picker.pickImage(
                    source: ImageSource.gallery,
                  );
                  if (pickedFile != null && mounted) {
                    setState(() => _imageFile = File(pickedFile.path));
                  }
                } catch (e) {
                  debugPrint('Error picking gallery: $e');
                }
              },
              child: Row(
                children: [
                  const Icon(
                    Icons.photo_library_rounded,
                    color: FixoraColors.primaryAccent,
                  ),
                  const SizedBox(width: FixoraSpacing.md),
                  Text(
                    'Choose from Gallery',
                    style: FixoraTypography.titleMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onNextPressed() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: FixoraColors.primaryBackground.withValues(alpha: 0.92),
      builder: (dialogCtx) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: FixoraSpacing.xl),
            child: FixoraCard(
              padding: const EdgeInsets.all(FixoraSpacing.xl),
              borderRadius: FixoraSpacing.radiusXl,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1500),
                onEnd: () {
                  Navigator.pop(dialogCtx);
                  Navigator.of(context).push(
                    SmoothPageRoute(
                      page: BookServiceScreen(category: widget.category),
                    ),
                  );
                },
                builder: (context, value, _) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 96,
                        height: 96,
                        child: Stack(
                          children: [
                            Positioned(
                              left: 8,
                              top: 8,
                              child: Transform.rotate(
                                angle: value * 3.14159 * 4,
                                child: const Icon(
                                  Icons.settings_rounded,
                                  size: 56,
                                  color: FixoraColors.primaryAccent,
                                ),
                              ),
                            ),
                            Positioned(
                              right: 8,
                              bottom: 8,
                              child: Transform.rotate(
                                angle: -value * 3.14159 * 6,
                                child: const Icon(
                                  Icons.settings_rounded,
                                  size: 36,
                                  color: FixoraColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: FixoraSpacing.md),
                      Text(
                        'Analyzing Request...',
                        style: FixoraTypography.titleMedium.copyWith(
                          decoration: TextDecoration.none,
                        ),
                      ),
                      const SizedBox(height: FixoraSpacing.sm),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: value,
                          minHeight: 4,
                          backgroundColor: FixoraColors.elevatedSurface,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            FixoraColors.primaryAccent,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: FixoraAppBar(
        title: 'Problem Details',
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
              const FixoraPageHeader(
                eyebrow: 'DIAGNOSTICS',
                title: 'Describe the Issue',
                subtitle:
                    'Provide details or record a voice note so our technician arrives prepared.',
              ),
              const SizedBox(height: FixoraSpacing.lg),
              FixoraCard(
                padding: const EdgeInsets.all(FixoraSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FixoraInputField(
                      controller: _productNameController,
                      label: 'Product / Service Name',
                      hintText: 'Enter product or vehicle system',
                      prefixIcon: Icons.build_outlined,
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Problem Statement',
                          style: FixoraTypography.labelMedium.copyWith(
                            color: FixoraColors.textSecondary,
                          ),
                        ),
                        if (_isRecording)
                          Text(
                            'Listening...',
                            style: FixoraTypography.caption.copyWith(
                              color: FixoraColors.primaryAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: FixoraSpacing.xs),
                    Stack(
                      children: [
                        FixoraInputField(
                          controller: _problemStatementController,
                          hintText: 'Describe symptoms, noise, or error codes...',
                          maxLines: 5,
                        ),
                        Positioned(
                          bottom: 10,
                          right: 10,
                          child: GestureDetector(
                            onTapDown: (_) {
                              if (_speechEnabled) {
                                _startListening();
                              } else {
                                setState(() => _isRecording = true);
                              }
                            },
                            onTapUp: (_) => _stopListening(),
                            onTapCancel: _stopListening,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: EdgeInsets.all(_isRecording ? 11 : 8),
                              decoration: BoxDecoration(
                                color: _isRecording
                                    ? FixoraColors.primaryAccent
                                    : FixoraColors.elevatedSurface,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _isRecording
                                      ? FixoraColors.primaryAccent
                                      : FixoraColors.border,
                                ),
                              ),
                              child: Icon(
                                Icons.mic_rounded,
                                color: _isRecording
                                    ? Colors.white
                                    : FixoraColors.primaryAccent,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: FixoraSpacing.md),
                    FixoraSecondaryButton(
                      label: "Can't identify issue? Submit for inspection",
                      icon: Icons.support_agent_rounded,
                      height: FixoraSpacing.compactButtonHeight,
                      onPressed: () {
                        Navigator.of(context).push(
                          SmoothPageRoute(
                            page: const CustomRequestSuccessScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: FixoraSpacing.lg),
              Text('ADD IMAGE (OPTIONAL)', style: FixoraTypography.eyebrow),
              const SizedBox(height: FixoraSpacing.xs),
              FixoraCard(
                onTap: _pickImage,
                padding: const EdgeInsets.all(FixoraSpacing.md),
                child: _imageFile != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(
                          FixoraSpacing.radiusSm,
                        ),
                        child: Stack(
                          alignment: Alignment.topRight,
                          children: [
                            Image.file(
                              _imageFile!,
                              height: 190,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: FixoraIconButton(
                                icon: Icons.close_rounded,
                                size: 34,
                                iconSize: 16,
                                isCircular: true,
                                backgroundColor: FixoraColors.primaryBackground
                                    .withValues(alpha: 0.8),
                                onPressed: () =>
                                    setState(() => _imageFile = null),
                              ),
                            ),
                          ],
                        ),
                      )
                    : Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: FixoraColors.elevatedSurface,
                              borderRadius: BorderRadius.circular(
                                FixoraSpacing.radiusSm,
                              ),
                            ),
                            child: const Icon(
                              Icons.add_a_photo_outlined,
                              color: FixoraColors.primaryAccent,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: FixoraSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Upload photo',
                                  style: FixoraTypography.titleMedium.copyWith(
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  'Helps technician diagnose faster',
                                  style: FixoraTypography.caption,
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: FixoraColors.textMuted,
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: FixoraSpacing.xl),
              FixoraPrimaryButton(
                label: 'Next',
                icon: Icons.arrow_forward_rounded,
                onPressed: _onNextPressed,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
