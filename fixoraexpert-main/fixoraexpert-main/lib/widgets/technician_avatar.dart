import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/colors.dart';
import '../services/settings_provider.dart';

class TechnicianAvatar extends StatelessWidget {
  final double size;
  final bool showEditBadge;
  final VoidCallback? onTap;
  final String? imagePath;

  const TechnicianAvatar({
    super.key,
    this.size = 56.0,
    this.showEditBadge = false,
    this.onTap,
    this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);
    final effectivePath = imagePath ?? settings.customProfileImagePath;
    final colors = AppColors.of(context);

    Widget imageWidget;
    if (effectivePath != null &&
        (effectivePath.startsWith('http://') ||
            effectivePath.startsWith('https://'))) {
      imageWidget = Image.network(
        effectivePath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (ctx, _, __) => Container(
          width: size,
          height: size,
          color: colors.secondaryTeal,
          child: Icon(Icons.person, color: colors.white, size: size * 0.6),
        ),
      );
    } else if (effectivePath != null && File(effectivePath).existsSync()) {
      imageWidget = Image.file(
        File(effectivePath),
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    } else {
      imageWidget = Image.asset(
        'assets/images/technician-avatar.jpg',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (ctx, _, __) => Container(
          width: size,
          height: size,
          color: colors.secondaryTeal,
          child: Icon(Icons.person, color: colors.white, size: size * 0.6),
        ),
      );
    }

    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: colors.copperGold,
          width: (size * 0.035).clamp(1.8, 3.0),
        ),
        boxShadow: [
          BoxShadow(
            color: colors.copperGold.withOpacity(0.25),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size),
        child: imageWidget,
      ),
    );

    if (!showEditBadge) {
      return onTap != null
          ? GestureDetector(onTap: onTap, child: avatar)
          : avatar;
    }

    final badgeSize = (size * 0.32).clamp(22.0, 32.0);

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: badgeSize,
              height: badgeSize,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFC77A3B), Color(0xFFF2B66D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                border: Border.all(color: colors.cardBg, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.camera_alt_rounded,
                size: badgeSize * 0.55,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
