import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../widgets/primary_button.dart';
import '../../models/technician_model.dart';
import '../../services/technician_service.dart';
import '../../services/app_localization.dart';

class ServiceAreaScreen extends StatefulWidget {
  const ServiceAreaScreen({super.key});

  @override
  State<ServiceAreaScreen> createState() => _ServiceAreaScreenState();
}

class _ServiceAreaScreenState extends State<ServiceAreaScreen> {
  TechnicianModel? _technician;
  final _localityController = TextEditingController();
  int _radiusKm = 10;
  bool _isLoading = false;
  bool _isSaving = false;

  final List<int> _radiusPresets = [5, 10, 15, 25];

  // Common Sectors in Chennai for fast selection
  final List<Map<String, dynamic>> _sectorPresets = [
    {
      'name': 'Sector 48, Metro Industrial Area',
      'lat': 13.0827,
      'lon': 80.2107
    },
    {'name': 'Sector 49, Anna Nagar West', 'lat': 13.0930, 'lon': 80.2220},
    {'name': 'Sector 50, Koyambedu Hub', 'lat': 13.0720, 'lon': 80.1980},
    {'name': 'Sector 46, Kilpauk Zone', 'lat': 13.0810, 'lon': 80.2390},
  ];

  double _currentLat = 13.0827;
  double _currentLon = 80.2107;

  @override
  void initState() {
    super.initState();
    _loadTechnician();
  }

  @override
  void dispose() {
    _localityController.dispose();
    super.dispose();
  }

  Future<void> _loadTechnician() async {
    setState(() => _isLoading = true);
    final tech = await TechnicianService.getCurrentSession();
    if (!mounted) return;
    setState(() {
      _technician = tech;
      _localityController.text =
          tech?.serviceAreaLocality ?? 'Sector 48, Metro Industrial Area';
      _radiusKm = tech?.serviceRadiusKm ?? 10;
      _currentLat = tech?.latitude ?? 13.0827;
      _currentLon = tech?.longitude ?? 80.2107;
      _isLoading = false;
    });
  }

  Future<void> _handleSave() async {
    if (_localityController.text.trim().isEmpty) return;

    setState(() => _isSaving = true);
    final res = await TechnicianService.updateServiceArea(
      locality: _localityController.text.trim(),
      radiusKm: _radiusKm,
      latitude: _currentLat,
      longitude: _currentLon,
    );
    setState(() => _isSaving = false);

    if (!mounted) return;
    if (res['success'] == true) {
      final colors = AppColors.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: colors.cardBg,
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: AppColors.success),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Service area & radius updated! Nearby requests updated automatically.',
                  style: TextStyle(color: colors.textPrimary, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.primaryDarkTeal,
        title: Text('Service Area'.tr(context)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.copperGold),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: colors.copperGold))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TECHNICIAN SERVICE JURISDICTION',
                      style: TextStyle(
                          color: colors.copperGold,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Service Area Settings',
                      style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'The FIXORA dispatch system matches service requests based on your primary location, specialization, and service radius.',
                      style:
                          TextStyle(color: colors.textSecondary, fontSize: 13),
                    ),
                    const SizedBox(height: 20),

                    // Current Summary Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: colors.cardGradient,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border, width: 1.2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.location_on,
                                  color: colors.copperGold, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Primary Location',
                                        style: TextStyle(
                                            color: colors.textSecondary,
                                            fontSize: 11)),
                                    Text(
                                      _localityController.text,
                                      style: TextStyle(
                                          color: colors.textPrimary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Service Radius',
                                      style: TextStyle(
                                          color: colors.textSecondary,
                                          fontSize: 11)),
                                  Text('$_radiusKm km',
                                      style: TextStyle(
                                          color: colors.copperGold,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16)),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('Specialization',
                                      style: TextStyle(
                                          color: colors.textSecondary,
                                          fontSize: 11)),
                                  Text(
                                    _technician?.specializations.join(', ') ??
                                        'Electrical',
                                    style: TextStyle(
                                        color: colors.textPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // CHANGE SERVICE RADIUS
                    Text(
                      'CHANGE SERVICE RADIUS',
                      style: TextStyle(
                          color: colors.copperGold,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: colors.cardGradient,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border, width: 1.2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Select Operational Radius',
                                  style: TextStyle(
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.bold)),
                              Text('$_radiusKm km',
                                  style: TextStyle(
                                      color: colors.copperGold,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: _radiusPresets.map((r) {
                              final isSel = _radiusKm == r;
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 4.0),
                                  child: InkWell(
                                    onTap: () => setState(() => _radiusKm = r),
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10),
                                      decoration: BoxDecoration(
                                        color: isSel
                                            ? colors.copperGold.withOpacity(0.2)
                                            : colors.cardBg,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: isSel
                                              ? colors.copperGold
                                              : colors.border,
                                          width: isSel ? 1.5 : 1,
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          '$r km',
                                          style: TextStyle(
                                            color: isSel
                                                ? colors.copperGold
                                                : colors.textSecondary,
                                            fontWeight: isSel
                                                ? FontWeight.w900
                                                : FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // CHANGE LOCATION
                    Text(
                      'CHANGE PRIMARY LOCATION / SECTOR',
                      style: TextStyle(
                          color: colors.copperGold,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _localityController,
                      style: TextStyle(color: colors.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'e.g. Sector 48, Metro Industrial Area',
                        prefixIcon: Icon(Icons.pin_drop_outlined,
                            color: colors.copperGold),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Quick Preset Chips for Metro Sectors
                    Text('Quick Sector Select:',
                        style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _sectorPresets.map((preset) {
                        final isSel =
                            _localityController.text == preset['name'];
                        return ActionChip(
                          backgroundColor:
                              isSel ? colors.primaryDarkTeal : colors.cardBg,
                          side: BorderSide(
                              color: isSel ? colors.copperGold : colors.border),
                          label: Text(
                            preset['name'] as String,
                            style: TextStyle(
                              color: isSel
                                  ? colors.copperGold
                                  : colors.textSecondary,
                              fontSize: 11,
                              fontWeight:
                                  isSel ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                          onPressed: () {
                            setState(() {
                              _localityController.text =
                                  preset['name'] as String;
                              _currentLat = preset['lat'] as double;
                              _currentLon = preset['lon'] as double;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 32),

                    PrimaryButton(
                      title: 'Save Service Area & Radius',
                      loading: _isSaving,
                      onPress: _handleSave,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
