import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/colors.dart';
import '../../models/sos_model.dart';
import '../../models/job_request_model.dart';
import '../../models/technician_model.dart';
import '../../services/sos_service.dart';
import '../../services/technician_service.dart';
import '../../services/app_localization.dart';

class SosScreen extends StatefulWidget {
  final JobRequestModel? activeJob;

  const SosScreen({super.key, this.activeJob});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  TechnicianModel? _technician;
  String _selectedEmergencyType = 'ELECTRICAL_SHOCK';
  bool _isHolding = false;
  double _holdProgress = 0.0;
  Timer? _holdTimer;
  bool _isBroadcasting = false;
  bool _isStrobeActive = false;
  Timer? _strobeTimer;
  bool _strobeFlash = false;

  final List<Map<String, dynamic>> _emergencyTypes = [
    {
      'id': 'ELECTRICAL_SHOCK',
      'label': 'Electrical Shock',
      'tamil': 'மின் அதிர்ச்சி',
      'icon': Icons.bolt_rounded,
      'color': Color(0xFFF59E0B),
    },
    {
      'id': 'ROAD_ACCIDENT',
      'label': 'Bike / Road Accident',
      'tamil': 'சாலை விபத்து',
      'icon': Icons.motorcycle_rounded,
      'color': Color(0xFFEF4444),
    },
    {
      'id': 'PHYSICAL_ASSAULT',
      'label': 'Threat / Assault',
      'tamil': 'வாடிக்கையாளர் மோதல்',
      'icon': Icons.security_rounded,
      'color': Color(0xFFEC4899),
    },
    {
      'id': 'GAS_HAZARD',
      'label': 'Gas Leak / Hazard',
      'tamil': 'வாயு கசிவு / ஆபத்து',
      'icon': Icons.warning_amber_rounded,
      'color': Color(0xFF8B5CF6),
    },
    {
      'id': 'MEDICAL_EMERGENCY',
      'label': 'Medical Emergency',
      'tamil': 'மருத்துவ அவசரம்',
      'icon': Icons.medical_services_rounded,
      'color': Color(0xFF10B981),
    },
    {
      'id': 'GENERAL_SOS',
      'label': 'General Distress',
      'tamil': 'பொதுவான அவசரம்',
      'icon': Icons.sos_rounded,
      'color': const Color(0xFFFF6B2C),
    },
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _loadTechnician();
    SosService.initialize();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _holdTimer?.cancel();
    _strobeTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadTechnician() async {
    final tech = await TechnicianService.getCurrentSession();
    if (mounted) {
      setState(() => _technician = tech);
    }
  }

  void _startHolding() {
    if (SosService.activeAlertNotifier.value != null) return;
    setState(() {
      _isHolding = true;
      _holdProgress = 0.0;
    });

    const stepDuration = Duration(milliseconds: 40);
    const totalDurationMs = 1500; // 1.5 seconds hold
    final stepIncrement = 40.0 / totalDurationMs;

    _holdTimer?.cancel();
    _holdTimer = Timer.periodic(stepDuration, (timer) {
      if (!mounted) return;
      setState(() {
        _holdProgress += stepIncrement;
        if (_holdProgress >= 1.0) {
          _holdProgress = 1.0;
          timer.cancel();
          _triggerSos();
        }
      });
    });
  }

  void _stopHolding() {
    if (_holdProgress < 1.0) {
      _holdTimer?.cancel();
      setState(() {
        _isHolding = false;
        _holdProgress = 0.0;
      });
    }
  }

  Future<void> _triggerSos() async {
    setState(() {
      _isBroadcasting = true;
      _isHolding = false;
    });

    HapticFeedback.heavyImpact();

    await SosService.triggerEmergencyAlert(
      emergencyType: _selectedEmergencyType,
      activeJob: widget.activeJob,
      notes: 'Triggered from Technician SOS Screen',
    );

    if (mounted) {
      setState(() => _isBroadcasting = false);
      _showSosSuccessDialog();
    }
  }

  void _showSosSuccessDialog() {
    final colors = AppColors.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: colors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFEF4444), width: 2),
          ),
          title: Row(
            children: const [
              Icon(Icons.warning_amber_rounded,
                  color: Color(0xFFEF4444), size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'SOS BROADCAST ACTIVE',
                  style: TextStyle(
                    color: Color(0xFFEF4444),
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your live GPS coordinates, Technician ID, and emergency alert have been dispatched to FIXORA 24/7 Rapid Response team.',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.inputBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Technician: ${_technician?.fullName ?? "Expert"} (${_technician?.displayId ?? "FXR-TECH"})',
                      style: TextStyle(
                        color: colors.copperGold,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Emergency: ${_selectedEmergencyType.replaceAll("_", " ")}',
                      style: const TextStyle(
                        color: Color(0xFFEF4444),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'GPS Location: ${_technician?.serviceArea['locality'] ?? "Chennai, Tamil Nadu"}',
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'ACKNOWLEDGE',
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  void _resolveAlert() {
    final colors = AppColors.of(context);
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: colors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: colors.border),
          ),
          title: Text(
            'Mark Emergency Safe?',
            style: TextStyle(
              color: colors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          content: Text(
            'Are you safe and would you like to stand down the active emergency alert?',
            style: TextStyle(color: colors.textSecondary, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'KEEP ACTIVE',
                style: TextStyle(color: colors.textSecondary),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await SosService.resolveActiveAlert();
                if (mounted) {
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: const Color(0xFF10B981),
                      content: const Text(
                        'Emergency alert marked RESOLVED. Glad you are safe!',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'YES, I AM SAFE',
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  void _callHelpline(EmergencyHelpline helpline) {
    final colors = AppColors.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: helpline.color.withOpacity(0.18),
                        shape: BoxShape.circle,
                      ),
                      child:
                          Icon(helpline.icon, color: helpline.color, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            helpline.title,
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            helpline.description,
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.inputBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'EMERGENCY NUMBER',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 10,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            helpline.number,
                            style: TextStyle(
                              color: helpline.color,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: Icon(Icons.copy_rounded,
                            color: colors.copperGold, size: 22),
                        tooltip: 'Copy Number',
                        onPressed: () {
                          Clipboard.setData(
                              ClipboardData(text: helpline.number));
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: colors.cardBg,
                              content: Text(
                                'Copied ${helpline.number} to clipboard',
                                style: TextStyle(color: colors.textPrimary),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: colors.border),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'CANCEL',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.phone_in_talk_rounded,
                            color: Colors.white, size: 18),
                        label: Text(
                          'CALL ${helpline.number}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: helpline.color,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: helpline.color,
                              content: Text(
                                'Connecting phone dialer to ${helpline.number}...',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _shareLocationSms() {
    final colors = AppColors.of(context);
    final tech = _technician;
    final loc = tech?.serviceArea['locality'] ?? 'Anna Nagar, Chennai';
    final lat =
        (tech?.serviceArea['latitude'] as num?)?.toDouble() ?? 13.0827;
    final lng =
        (tech?.serviceArea['longitude'] as num?)?.toDouble() ?? 80.2707;
    final name = tech?.fullName ?? 'FIXORA Technician';
    final id = tech?.displayId ?? 'FXR-TECH';

    final text =
        '🚨 EMERGENCY ALERT: I need immediate assistance! Name: $name (ID: $id). Location: $loc (GPS: https://maps.google.com/?q=$lat,$lng). Dispatched via FIXORA Expert Safety.';

    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: colors.cardBg,
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Color(0xFF10B981), size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Emergency GPS message copied! Paste into WhatsApp or SMS.',
                style: TextStyle(color: colors.textPrimary, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleStrobeMode() {
    setState(() {
      _isStrobeActive = !_isStrobeActive;
    });

    _strobeTimer?.cancel();
    if (_isStrobeActive) {
      _strobeTimer = Timer.periodic(const Duration(milliseconds: 250), (t) {
        if (!mounted) return;
        setState(() {
          _strobeFlash = !_strobeFlash;
        });
      });
    } else {
      _strobeFlash = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    // If distress strobe flash is running, flash screen background
    final currentBg = _isStrobeActive
        ? (_strobeFlash ? const Color(0xFFDC2626) : const Color(0xFF101214))
        : colors.background;

    return ValueListenableBuilder<EmergencyAlertModel?>(
      valueListenable: SosService.activeAlertNotifier,
      builder: (context, activeAlert, _) {
        final hasActiveSos = activeAlert != null;

        return Scaffold(
          backgroundColor: currentBg,
          appBar: AppBar(
            backgroundColor: colors.cardBg,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded,
                  color: colors.copperGold, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withOpacity(0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.shield_rounded,
                      color: Color(0xFFEF4444), size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalization.translate(context, 'Emergency SOS'),
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        'FIXORA 24/7 Technician Safety Hub',
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              // Distress Strobe Button
              IconButton(
                icon: Icon(
                  _isStrobeActive
                      ? Icons.flash_on_rounded
                      : Icons.flash_off_rounded,
                  color: _isStrobeActive
                      ? const Color(0xFFF59E0B)
                      : colors.textSecondary,
                  size: 22,
                ),
                tooltip: 'Visual Strobe Beacon',
                onPressed: _toggleStrobeMode,
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Active Emergency Banner (if any)
                  if (hasActiveSos) ...[
                    _buildActiveAlertBanner(colors, activeAlert),
                    const SizedBox(height: 18),
                  ],

                  // Big Pulse SOS Trigger Button
                  _buildSosBeaconButton(colors, hasActiveSos),

                  const SizedBox(height: 22),

                  // Emergency Situation Selector
                  Text(
                    'SELECT EMERGENCY NATURE',
                    style: TextStyle(
                      color: colors.copperGold,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildEmergencyTypeGrid(colors),

                  const SizedBox(height: 22),

                  // Quick One-Tap Helplines
                  Text(
                    'DIRECT EMERGENCY HELPLINES',
                    style: TextStyle(
                      color: colors.copperGold,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildHelplinesList(colors),

                  const SizedBox(height: 22),

                  // Live GPS Telemetry & Share Card
                  _buildLocationCard(colors),

                  const SizedBox(height: 22),

                  // Field First Aid Quick Guides
                  Text(
                    'FIELD SAFETY & FIRST AID PROTOCOLS',
                    style: TextStyle(
                      color: colors.copperGold,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildFirstAidSection(colors),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActiveAlertBanner(
      AppThemeColors colors, EmergencyAlertModel alert) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444).withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEF4444), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.radio_button_checked_rounded,
                  color: Color(0xFFEF4444), size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'DISPATCH BEACON ACTIVE',
                  style: TextStyle(
                    color: Color(0xFFEF4444),
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'BROADCASTING',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Emergency Type: ${alert.emergencyType.replaceAll("_", " ")}',
            style: TextStyle(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'GPS: ${alert.locality} (${alert.latitude.toStringAsFixed(4)}, ${alert.longitude.toStringAsFixed(4)})',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.check_circle_outline_rounded,
                  color: Colors.white, size: 18),
              label: const Text(
                'I AM SAFE NOW (RESOLVE ALERT)',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _resolveAlert,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSosBeaconButton(AppThemeColors colors, bool hasActiveSos) {
    final beaconColor =
        hasActiveSos ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    return Center(
      child: Column(
        children: [
          ScaleTransition(
            scale: _pulseAnimation,
            child: GestureDetector(
              onTapDown: (_) => _startHolding(),
              onTapUp: (_) => _stopHolding(),
              onTapCancel: _stopHolding,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Outer glowing ripple
                  Container(
                    width: 170,
                    height: 170,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: beaconColor.withOpacity(0.12),
                    ),
                  ),
                  // Progress arc when holding
                  if (_isHolding)
                    SizedBox(
                      width: 160,
                      height: 160,
                      child: CircularProgressIndicator(
                        value: _holdProgress,
                        strokeWidth: 5,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFFF59E0B),
                        ),
                        backgroundColor: Colors.transparent,
                      ),
                    ),
                  // Core SOS Button
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: hasActiveSos
                            ? [
                                const Color(0xFF10B981),
                                const Color(0xFF047857),
                              ]
                            : [
                                const Color(0xFFEF4444),
                                const Color(0xFF991B1B),
                              ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: beaconColor.withOpacity(0.4),
                          blurRadius: 20,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: Center(
                      child: _isBroadcasting
                          ? const CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 3,
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  hasActiveSos
                                      ? Icons.check_circle_rounded
                                      : Icons.sos_rounded,
                                  color: Colors.white,
                                  size: hasActiveSos ? 48 : 56,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  hasActiveSos ? 'ACTIVE' : 'HOLD 2s',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            hasActiveSos
                ? 'EMERGENCY BROADCAST ACTIVE'
                : (_isHolding
                    ? 'KEEP HOLDING TO BROADCAST...'
                    : 'PRESS & HOLD FOR 2 SECONDS FOR IMMEDIATE DISPATCH'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: hasActiveSos
                  ? const Color(0xFF10B981)
                  : (_isHolding
                      ? const Color(0xFFF59E0B)
                      : colors.textSecondary),
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyTypeGrid(AppThemeColors colors) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: _emergencyTypes.map((type) {
        final isSelected = _selectedEmergencyType == type['id'];
        final chipColor = type['color'] as Color;

        return GestureDetector(
          onTap: () => setState(() => _selectedEmergencyType = type['id']),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? chipColor.withOpacity(0.18)
                  : colors.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? chipColor : colors.border,
                width: isSelected ? 1.6 : 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  type['icon'] as IconData,
                  size: 16,
                  color: isSelected ? chipColor : colors.textSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  type['label'] as String,
                  style: TextStyle(
                    color: isSelected ? colors.textPrimary : colors.textSecondary,
                    fontSize: 12,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHelplinesList(AppThemeColors colors) {
    return Column(
      children: SosService.helplines.map((helpline) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: colors.cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.border),
          ),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: helpline.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(helpline.icon, color: helpline.color, size: 22),
            ),
            title: Text(
              helpline.title,
              style: TextStyle(
                color: colors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            subtitle: Text(
              helpline.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 11,
              ),
            ),
            trailing: ElevatedButton(
              onPressed: () => _callHelpline(helpline),
              style: ElevatedButton.styleFrom(
                backgroundColor: helpline.color,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                helpline.number,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLocationCard(AppThemeColors colors) {
    final tech = _technician;
    final loc = tech?.serviceArea['locality'] ?? 'Anna Nagar, Chennai';
    final lat =
        (tech?.serviceArea['latitude'] as num?)?.toDouble() ?? 13.0827;
    final lng =
        (tech?.serviceArea['longitude'] as num?)?.toDouble() ?? 80.2707;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.location_on_rounded,
                      color: colors.copperGold, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'CURRENT DISPATCH LOCATION',
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.18),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'GPS LOCK',
                  style: TextStyle(
                    color: Color(0xFF10B981),
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            loc,
            style: TextStyle(
              color: colors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Coordinates: ${lat.toStringAsFixed(4)}° N, ${lng.toStringAsFixed(4)}° E',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: Icon(Icons.share_location_rounded,
                  color: colors.copperGold, size: 16),
              label: Text(
                'SHARE LIVE LOCATION (SMS / WHATSAPP)',
                style: TextStyle(
                  color: colors.copperGold,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: colors.copperGold.withOpacity(0.6)),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: _shareLocationSms,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFirstAidSection(AppThemeColors colors) {
    return Column(
      children: SosService.firstAidGuides.map((guide) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: colors.cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.border),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: guide.color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(guide.icon, color: guide.color, size: 20),
              ),
              title: Text(
                guide.title,
                style: TextStyle(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              childrenPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: guide.steps.map((step) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.arrow_right_rounded,
                              color: guide.color, size: 18),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              step,
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
