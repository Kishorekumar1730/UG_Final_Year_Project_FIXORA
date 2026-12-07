import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/fixora_colors.dart';
import '../../theme/fixora_spacing.dart';
import '../../theme/fixora_typography.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/fixora_buttons.dart';
import '../../widgets/fixora_common.dart';
import '../../widgets/fixora_service_cards.dart';
import 'problem_description_screen.dart';

class ApplianceItem {
  final String name;
  final String imagePath;

  ApplianceItem(this.name, this.imagePath);
}

class HomeAppliancesScreen extends StatefulWidget {
  const HomeAppliancesScreen({super.key});

  @override
  State<HomeAppliancesScreen> createState() => _HomeAppliancesScreenState();
}

class _HomeAppliancesScreenState extends State<HomeAppliancesScreen> {
  int _selectedIndex = -1;

  final List<ApplianceItem> appliances = [
    ApplianceItem('Refrigerator', 'assets/images/appliances/refrigerator_3d.png'),
    ApplianceItem('Television', 'assets/images/appliances/television_3d.png'),
    ApplianceItem('Air cooler', 'assets/images/appliances/air_cooler_3d.png'),
    ApplianceItem('Mixer grinder', 'assets/images/appliances/mixer_grinder_3d.png'),
    ApplianceItem('Microwave', 'assets/images/appliances/microwave_3d.png'),
    ApplianceItem('Dishwasher', 'assets/images/appliances/dishwasher_3d.png'),
    ApplianceItem(
      'Washing Machine',
      'assets/images/appliances/washing_machine_3d.png',
    ),
    ApplianceItem('Ceiling Fan', 'assets/images/appliances/ceiling_fan_3d.png'),
    ApplianceItem(
      'Vacuum Cleaner',
      'assets/images/appliances/vacuum_cleaner_3d.png',
    ),
    ApplianceItem('Speaker', 'assets/images/appliances/speaker_3d.png'),
  ];

  void _handleNext() {
    if (_selectedIndex == -1) return;
    final appState = Provider.of<AppState>(context, listen: false);
    final selectedLabel = appliances[_selectedIndex].name.toLowerCase();

    ServiceCategory? matchedCat;
    ServiceItem? matchedItem;
    for (final cat in appState.categories) {
      for (final item in cat.items) {
        final itemLower = item.name.toLowerCase();
        if (selectedLabel.contains('fan') && itemLower.contains('fan')) {
          matchedCat = cat;
          matchedItem = item;
          break;
        } else if (selectedLabel.contains('washing') &&
            itemLower.contains('washing')) {
          matchedCat = cat;
          matchedItem = item;
          break;
        } else if (selectedLabel.contains('refrigerator') &&
            itemLower.contains('refrigerator')) {
          matchedCat = cat;
          matchedItem = item;
          break;
        } else if (selectedLabel.contains('air conditioner') &&
            itemLower.contains('ac ')) {
          matchedCat = cat;
          matchedItem = item;
          break;
        }
      }
      if (matchedItem != null) break;
    }

    final baseCat = matchedCat ??
        appState.categories.firstWhere(
          (cat) => cat.isHome,
          orElse: () => appState.categories[0],
        );
    final orderedItems = matchedItem == null
        ? baseCat.items
        : [
            matchedItem,
            ...baseCat.items.where((i) => i.id != matchedItem!.id),
          ];
    final targetCat = ServiceCategory(
      id: baseCat.id,
      name: baseCat.name,
      iconName: baseCat.iconName,
      description: baseCat.description,
      items: orderedItems,
      isHome: baseCat.isHome,
    );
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
        title: 'Home Appliances',
        subtitle: 'Select an appliance to diagnose',
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: GridView.builder(
                padding: EdgeInsets.all(horizontalPad),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: FixoraSpacing.sm,
                  mainAxisSpacing: FixoraSpacing.sm,
                  childAspectRatio: width < 360 ? 0.92 : 1.0,
                ),
                itemCount: appliances.length,
                itemBuilder: (context, index) {
                  final item = appliances[index];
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
                      'Selected: ${appliances[_selectedIndex].name}',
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
