import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_card.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_service_cards.dart';
import 'add_own_service_screen.dart';
import 'problem_description_screen.dart';

class OtherItem {
  final String name;
  final String imagePath;

  OtherItem(this.name, this.imagePath);
}

class OthersScreen extends StatefulWidget {
  const OthersScreen({super.key});

  @override
  State<OthersScreen> createState() => _OthersScreenState();
}

class _OthersScreenState extends State<OthersScreen> {
  int _selectedIndex = -1;

  final List<OtherItem> othersItems = [
    OtherItem('Plumbing', 'assets/images/others/plumbing_3d.png'),
    OtherItem('Cleaning', 'assets/images/others/cleaning_3d.png'),
    OtherItem('Electrician', 'assets/images/others/electrician_3d.png'),
    OtherItem('CCTV', 'assets/images/others/cctv_3d.png'),
    OtherItem('Gas stove', 'assets/images/others/gas_stove_3d.png'),
    OtherItem('Trimming', 'assets/images/others/trimming_3d.png'),
    OtherItem('Acting driver', 'assets/images/others/acting_driver_3d.png'),
    OtherItem('Painting', 'assets/images/others/painting_3d.png'),
  ];

  void _handleNext() {
    if (_selectedIndex == -1) return;
    final appState = Provider.of<AppState>(context, listen: false);
    final selectedLabel = othersItems[_selectedIndex].name.toLowerCase();

    ServiceCategory? matchedCat;
    for (final cat in appState.categories) {
      final lowerCat = cat.name.toLowerCase();
      if (selectedLabel.contains('plumb') && lowerCat.contains('plumb')) {
        matchedCat = cat;
        break;
      } else if (selectedLabel.contains('electric') &&
          lowerCat.contains('electric')) {
        matchedCat = cat;
        break;
      }
    }

    final targetCat = matchedCat ??
        (appState.categories.isNotEmpty
            ? appState.categories.last
            : ServiceCategory(
                id: 'plumbing-services',
                name: 'Plumbing & Water Systems',
                iconName: 'plumbing',
                description: 'Utility Services',
                isHome: true,
                items: [],
              ));
    Navigator.of(context).push(
      SmoothPageRoute(
        page: ProblemDescriptionScreen(category: targetCat),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontalPad = FixoraSpacing.horizontalPadding(context);
    final crossAxisCount = width >= 600 ? 3 : 2;

    return Scaffold(
      backgroundColor: FixoraColors.primaryBackground,
      appBar: const FixoraAppBar(
        title: 'Home & Utility Services',
        subtitle: 'Select a category or describe your own request',
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                FixoraSpacing.sm,
                horizontalPad,
                FixoraSpacing.xs,
              ),
              child: FixoraCard(
                onTap: () {
                  Navigator.of(context).push(
                    SmoothPageRoute(page: const AddOwnServiceScreen()),
                  );
                },
                gradient: FixoraColors.promoCardGradient,
                borderColor: FixoraColors.primaryAccent.withValues(alpha: 0.4),
                padding: const EdgeInsets.symmetric(
                  horizontal: FixoraSpacing.md,
                  vertical: FixoraSpacing.sm,
                ),
                borderRadius: FixoraSpacing.radiusMd,
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: FixoraColors.primaryAccent.withValues(
                          alpha: 0.16,
                        ),
                        borderRadius: BorderRadius.circular(
                          FixoraSpacing.radiusSm,
                        ),
                      ),
                      child: const Icon(
                        Icons.add_circle_outline_rounded,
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
                            'Add Own Request',
                            style: FixoraTypography.titleMedium.copyWith(
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'Describe a custom service with photo & voice',
                            style: FixoraTypography.caption,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: FixoraColors.primaryAccent,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: EdgeInsets.all(horizontalPad),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: FixoraSpacing.sm,
                  mainAxisSpacing: FixoraSpacing.sm,
                  childAspectRatio: width < 360 ? 0.92 : 1.0,
                ),
                itemCount: othersItems.length,
                itemBuilder: (context, index) {
                  final item = othersItems[index];
                  return FixoraServiceGridTile(
                    name: item.name,
                    assetPath: item.imagePath,
                    isSelected: _selectedIndex == index,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedIndex = index);
                    },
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
                color: FixoraColors.secondaryBackground,
                border: Border(
                  top: BorderSide(color: FixoraColors.borderSubtle),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_selectedIndex != -1) ...[
                    Text(
                      'Selected: ${othersItems[_selectedIndex].name}',
                      style: FixoraTypography.caption.copyWith(
                        color: FixoraColors.primaryAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: FixoraSpacing.xs),
                  ],
                  FixoraPrimaryButton(
                    label: 'Next',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: _selectedIndex == -1 ? null : _handleNext,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
