import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_dialogs.dart';
import '../../widgets/fixora_input_field.dart';
import 'custom_request_success_screen.dart';

class AddOwnServiceScreen extends StatefulWidget {
  const AddOwnServiceScreen({super.key});

  @override
  State<AddOwnServiceScreen> createState() => _AddOwnServiceScreenState();
}

class _AddOwnServiceScreenState extends State<AddOwnServiceScreen> {
  final TextEditingController _textController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final SpeechToText _speechToText = SpeechToText();

  bool _isRecording = false;
  bool _speechEnabled = false;
  File? _imageFile;

  @override
  void initState() {
    super.initState();
    _initSpeech();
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
      _textController.text = result.recognizedWords;
    });
  }

  @override
  void dispose() {
    _textController.dispose();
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

  void _proceedToNext() {
    Navigator.of(context).push(
      SmoothPageRoute(
        page: const CustomRequestSuccessScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = FixoraSpacing.horizontalPadding(context);

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: const FixoraAppBar(title: 'Custom Request'),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(horizontalPad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FixoraPageHeader(
                eyebrow: 'BESPOKE SERVICE',
                title: 'Describe Your Need',
                subtitle:
                    'Type or use voice dictation and attach an optional photo for our dispatch team.',
              ),
              const SizedBox(height: FixoraSpacing.lg),
              FixoraCard(
                padding: const EdgeInsets.all(FixoraSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Service Description',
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
                          controller: _textController,
                          hintText:
                              'E.g., Unusual rattling near front axle or kitchen sink leak...',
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
                    const SizedBox(height: FixoraSpacing.xs),
                    Text(
                      'Hold the microphone button to speak your issue.',
                      style: FixoraTypography.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: FixoraSpacing.lg),
              Text(
                'REFERENCE IMAGE (OPTIONAL)',
                style: FixoraTypography.eyebrow,
              ),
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
                                  'Camera or photo library',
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
              const SizedBox(height: FixoraSpacing.xxl),
              FixoraPrimaryButton(
                label: 'Submit Request',
                icon: Icons.send_rounded,
                onPressed: _proceedToNext,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
