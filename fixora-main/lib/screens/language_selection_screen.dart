import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme/fixora_colors.dart';
import '../theme/fixora_spacing.dart';
import '../theme/fixora_typography.dart';
import '../utils/page_transitions.dart';
import '../widgets/fixora_buttons.dart';
import '../widgets/fixora_card.dart';
import 'auth_selection_screen.dart';

class LanguageOption {
  final String name;
  final String englishName;
  final String code;

  LanguageOption({
    required this.name,
    required this.englishName,
    required this.code,
  });
}

class LanguageSelectionScreen extends StatefulWidget {
  final bool isFromOnboarding;

  const LanguageSelectionScreen({super.key, this.isFromOnboarding = true});

  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  final List<LanguageOption> _languages = [
    LanguageOption(name: 'English', englishName: 'English', code: 'en'),
    LanguageOption(name: 'தமிழ்', englishName: 'Tamil', code: 'ta'),
    LanguageOption(name: 'العربية', englishName: 'Arabic', code: 'ar'),
    LanguageOption(name: 'తెలుగు', englishName: 'Telugu', code: 'te'),
    LanguageOption(name: 'हिन्दी', englishName: 'Hindi', code: 'hi'),
    LanguageOption(name: 'മലയാളം', englishName: 'Malayalam', code: 'ml'),
    LanguageOption(name: 'ಕನ್ನಡ', englishName: 'Kannada', code: 'kn'),
    LanguageOption(name: 'मराठी', englishName: 'Marathi', code: 'mr'),
    LanguageOption(name: 'বাংলা', englishName: 'Bengali', code: 'bn'),
    LanguageOption(name: 'ગુજરાતી', englishName: 'Gujarati', code: 'gu'),
    LanguageOption(name: 'ਪੰਜਾਬੀ', englishName: 'Punjabi', code: 'pa'),
    LanguageOption(name: 'Español', englishName: 'Spanish', code: 'es'),
    LanguageOption(name: 'Français', englishName: 'French', code: 'fr'),
    LanguageOption(name: 'Deutsch', englishName: 'German', code: 'de'),
    LanguageOption(name: 'Italiano', englishName: 'Italian', code: 'it'),
    LanguageOption(name: 'Português', englishName: 'Portuguese', code: 'pt'),
    LanguageOption(name: 'Русский', englishName: 'Russian', code: 'ru'),
    LanguageOption(name: '中文', englishName: 'Chinese', code: 'zh'),
    LanguageOption(name: '日本語', englishName: 'Japanese', code: 'ja'),
    LanguageOption(name: '한국어', englishName: 'Korean', code: 'ko'),
    LanguageOption(name: 'Türkçe', englishName: 'Turkish', code: 'tr'),
    LanguageOption(name: 'Tiếng Việt', englishName: 'Vietnamese', code: 'vi'),
    LanguageOption(
      name: 'Bahasa Indonesia',
      englishName: 'Indonesian',
      code: 'id',
    ),
    LanguageOption(name: 'ไทย', englishName: 'Thai', code: 'th'),
  ];

  late String _tempSelectedCode;

  @override
  void initState() {
    super.initState();
    _tempSelectedCode =
        context.read<AppState>().selectedLanguageCode;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontalPad = FixoraSpacing.horizontalPadding(context);
    final crossAxisCount = width >= 600 ? 3 : 2;

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: FixoraColors.subtleAmbientRadial,
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    FixoraSpacing.sm,
                    horizontalPad,
                    FixoraSpacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!widget.isFromOnboarding &&
                          Navigator.of(context).canPop()) ...[
                        FixoraIconButton(
                          icon: Icons.arrow_back_ios_new_rounded,
                          size: 40,
                          iconSize: 18,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(height: FixoraSpacing.md),
                      ],
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: FixoraColors.accentSoftFill,
                              borderRadius: BorderRadius.circular(
                                FixoraSpacing.radiusMd,
                              ),
                              border: Border.all(
                                color: FixoraColors.primaryAccent
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: const Icon(
                              Icons.language_rounded,
                              color: FixoraColors.primaryAccent,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: FixoraSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'LOCALIZATION',
                                  style: FixoraTypography.eyebrow,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Select Language',
                                  style: FixoraTypography.headlineLarge,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: FixoraSpacing.xs),
                      Text(
                        'Choose your preferred language to continue',
                        style: FixoraTypography.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: FixoraSpacing.xs),
                Expanded(
                  child: GridView.builder(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPad,
                      vertical: FixoraSpacing.xs,
                    ),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: FixoraSpacing.sm,
                      crossAxisSpacing: FixoraSpacing.sm,
                      childAspectRatio: width < 360 ? 1.25 : 1.4,
                    ),
                    itemCount: _languages.length,
                    itemBuilder: (context, index) {
                      final lang = _languages[index];
                      return _buildLanguageCard(
                        lang,
                        _tempSelectedCode == lang.code,
                      );
                    },
                  ),
                ),
                Container(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    FixoraSpacing.sm,
                    horizontalPad,
                    FixoraSpacing.md,
                  ),
                  decoration: const BoxDecoration(
                    color: FixoraColors.primaryBackground,
                    border: Border(
                      top: BorderSide(color: FixoraColors.borderSubtle),
                    ),
                  ),
                  child: FixoraPrimaryButton(
                    label: 'Continue',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: _handleConfirm,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageCard(LanguageOption lang, bool isSelected) {
    return FixoraCard(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          _tempSelectedCode = lang.code;
        });
      },
      isSelected: isSelected,
      padding: const EdgeInsets.symmetric(
        horizontal: FixoraSpacing.sm,
        vertical: FixoraSpacing.sm,
      ),
      borderRadius: FixoraSpacing.radiusMd,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  lang.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FixoraTypography.titleMedium.copyWith(
                    color: isSelected
                        ? FixoraColors.textPrimary
                        : FixoraColors.textSecondary,
                  ),
                ),
              ),
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? FixoraColors.primaryAccent
                        : FixoraColors.border,
                    width: 1.5,
                  ),
                ),
                child: isSelected
                    ? Center(
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: FixoraColors.primaryAccent,
                          ),
                        ),
                      )
                    : null,
              ),
            ],
          ),
          Text(
            lang.englishName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FixoraTypography.bodySmall.copyWith(
              color: isSelected
                  ? FixoraColors.primaryAccent
                  : FixoraColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  void _handleConfirm() {
    Provider.of<AppState>(context, listen: false)
        .setLanguage(_tempSelectedCode);

    if (widget.isFromOnboarding) {
      Navigator.of(context).pushReplacement(
        SmoothPageRoute(page: const AuthSelectionScreen()),
      );
    } else {
      Navigator.of(context).pop();
    }
  }
}
