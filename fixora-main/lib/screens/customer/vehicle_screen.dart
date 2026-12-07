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

class VehicleItem {
  final String name;
  final String imagePath;

  VehicleItem(this.name, this.imagePath);
}

class VehicleScreen extends StatefulWidget {
  const VehicleScreen({super.key});

  @override
  State<VehicleScreen> createState() => _VehicleScreenState();
}

class _VehicleScreenState extends State<VehicleScreen> {
  int _selectedIndex = -1;

  final List<VehicleItem> vehicles = [
    VehicleItem('Bus', 'assets/images/vehicles/bus_3d.png'),
    VehicleItem('Car', 'assets/images/vehicles/car_3d.png'),
    VehicleItem('Scooter', 'assets/images/vehicles/scooter_3d.png'),
    VehicleItem('Motor cycle', 'assets/images/vehicles/motorcycle_3d.png'),
    VehicleItem('Van', 'assets/images/vehicles/van_3d.png'),
    VehicleItem('Bicycle', 'assets/images/vehicles/bicycle_3d.png'),
    VehicleItem('Tractor', 'assets/images/vehicles/tractor_3d.png'),
    VehicleItem('Jeep', 'assets/images/vehicles/jeep_3d.png'),
    VehicleItem('Truck', 'assets/images/vehicles/truck_3d.png'),
    VehicleItem('Auto', 'assets/images/vehicles/auto_rickshaw_3d.png'),
  ];

  void _handleNext() {
    if (_selectedIndex == -1) return;
    final appState = Provider.of<AppState>(context, listen: false);
    final selectedLabel = vehicles[_selectedIndex].name.toLowerCase();

    final baseCat = appState.categories.firstWhere(
      (cat) => !cat.isHome,
      orElse: () => appState.categories.isNotEmpty
          ? appState.categories.last
          : ServiceCategory(
              id: 'vehicle-breakdown',
              name: 'Vehicle Breakdown & Roadside Assistance',
              iconName: 'directions_car',
              description: 'Roadside Care',
              isHome: false,
              items: [],
            ),
    );

    ServiceItem? preferredItem;
    if (selectedLabel.contains('motor') || selectedLabel.contains('bicycle')) {
      for (final item in baseCat.items) {
        if (item.slug.contains('two-wheeler') ||
            item.name.toLowerCase().contains('two-wheeler')) {
          preferredItem = item;
          break;
        }
      }
    }
    final orderedItems = preferredItem == null
        ? baseCat.items
        : [
            preferredItem,
            ...baseCat.items.where((i) => i.id != preferredItem!.id),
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
        title: 'Vehicle Care',
        subtitle: 'Select your vehicle type',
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
                itemCount: vehicles.length,
                itemBuilder: (context, index) {
                  final item = vehicles[index];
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
                      'Selected: ${vehicles[_selectedIndex].name}',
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
