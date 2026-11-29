import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../core/constants/colors.dart';
import '../models/job_request_model.dart';

/// Renders a dynamic customer problem image safely across all source types:
/// - Remote HTTPS/HTTP URL (Firebase Storage, Cloudinary, AWS S3)
/// - Base64 encoded data string
/// - Local device file path
/// - Local Flutter asset
class ProblemImageWidget extends StatelessWidget {
  final String imageSrc;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const ProblemImageWidget({
    super.key,
    required this.imageSrc,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final trimmed = imageSrc.trim();

    Widget imageContent;

    if (trimmed.isEmpty) {
      imageContent = _buildErrorFallback(colors);
    } else if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://')) {
      imageContent = Image.network(
        trimmed,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            width: width,
            height: height,
            color: colors.cardBg,
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: colors.copperGold,
                  value: loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded /
                          loadingProgress.expectedTotalBytes!
                      : null,
                ),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return _buildErrorFallback(colors, reason: 'Unable to load photo');
        },
      );
    } else if (trimmed.startsWith('data:image') ||
        (trimmed.length > 100 &&
            !trimmed.contains(' ') &&
            (trimmed.endsWith('=') || trimmed.contains('base64,')))) {
      try {
        final commaIdx = trimmed.indexOf(',');
        final base64Str =
            commaIdx != -1 ? trimmed.substring(commaIdx + 1) : trimmed;
        final bytes = base64Decode(base64Str);
        imageContent = Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (context, error, stackTrace) =>
              _buildErrorFallback(colors),
        );
      } catch (_) {
        imageContent = _buildErrorFallback(colors);
      }
    } else if (trimmed.startsWith('assets/')) {
      final safeAsset =
          (trimmed.contains('app_logo') || trimmed == 'assets/images/problems/')
              ? 'assets/images/problems/ac_clogged_filter.jpg'
              : trimmed;
      final fallbackUrl = getNetworkFallback(safeAsset);
      imageContent = Image.asset(
        safeAsset,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          debugPrint(
              '[ProblemImageWidget] Asset $safeAsset not bundled yet, loading CDN problem photo: $fallbackUrl');
          return Image.network(
            fallbackUrl,
            width: width,
            height: height,
            fit: fit,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return Container(
                width: width,
                height: height,
                color: colors.cardBg,
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.copperGold,
                    ),
                  ),
                ),
              );
            },
            errorBuilder: (_, __, ___) => _buildErrorFallback(colors),
          );
        },
      );
    } else {
      // Try local file system
      final file = File(trimmed);
      if (file.existsSync()) {
        imageContent = Image.file(
          file,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (context, error, stackTrace) =>
              _buildErrorFallback(colors),
        );
      } else {
        imageContent = _buildErrorFallback(colors);
      }
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: imageContent,
      );
    }

    return imageContent;
  }

  static String getNetworkFallback(String path) {
    final lower = path.toLowerCase();
    if (lower.contains('socket') ||
        lower.contains('burn') ||
        lower.contains('spark') ||
        (lower.contains('elect') && lower.contains('trip'))) {
      return 'https://images.unsplash.com/photo-1558494949-ef010cbdcc31?auto=format&fit=crop&w=800&q=80';
    }
    if (lower.contains('filter') ||
        lower.contains('clog') ||
        (lower.contains('ac') &&
            (lower.contains('cool') || lower.contains('vibrat')))) {
      return 'https://images.unsplash.com/photo-1621905251189-08b45d6a269e?auto=format&fit=crop&w=800&q=80';
    }
    if (lower.contains('pipe') ||
        lower.contains('valve') ||
        lower.contains('plumb') ||
        lower.contains('leak')) {
      return 'https://images.unsplash.com/photo-1585704032915-c3400ca199e7?auto=format&fit=crop&w=800&q=80';
    }
    if (lower.contains('wash') ||
        lower.contains('drum') ||
        lower.contains('appliance')) {
      return 'https://images.unsplash.com/photo-1626806787461-102c1bfaaea1?auto=format&fit=crop&w=800&q=80';
    }
    if (lower.contains('battery') ||
        lower.contains('inverter') ||
        lower.contains('acid')) {
      return 'https://images.unsplash.com/photo-1619642751034-765dfdf7c58e?auto=format&fit=crop&w=800&q=80';
    }
    if (lower.contains('water_leak') || lower.contains('wall')) {
      return 'https://images.unsplash.com/photo-1527515637462-cff94eecc1ac?auto=format&fit=crop&w=800&q=80';
    }
    if (lower.contains('panel') ||
        lower.contains('breaker') ||
        lower.contains('mcb') ||
        lower.contains('phase')) {
      return 'https://images.unsplash.com/photo-1544724569-5f546fd6f2b5?auto=format&fit=crop&w=800&q=80';
    }
    if (lower.contains('tank') || lower.contains('water_tank')) {
      return 'https://images.unsplash.com/photo-1504328345606-18bbc8c9d7d1?auto=format&fit=crop&w=800&q=80';
    }
    return 'https://images.unsplash.com/photo-1581092160607-ee22621dd758?auto=format&fit=crop&w=800&q=80';
  }

  Widget _buildErrorFallback(ThemeColors colors, {String? reason}) {
    final lower = imageSrc.toLowerCase();
    IconData categoryIcon = Icons.handyman_rounded;
    String categoryName = 'Equipment Issue';

    if (lower.contains('socket') ||
        lower.contains('burn') ||
        lower.contains('spark') ||
        lower.contains('elect') ||
        lower.contains('breaker') ||
        lower.contains('mcb')) {
      categoryIcon = Icons.bolt_rounded;
      categoryName = 'Electrical Component Defect';
    } else if (lower.contains('ac') ||
        lower.contains('cool') ||
        lower.contains('filter') ||
        lower.contains('blower')) {
      categoryIcon = Icons.ac_unit_rounded;
      categoryName = 'HVAC / Cooling Unit Issue';
    } else if (lower.contains('pipe') ||
        lower.contains('plumb') ||
        lower.contains('valve') ||
        lower.contains('leak') ||
        lower.contains('tank')) {
      categoryIcon = Icons.water_drop_rounded;
      categoryName = 'Plumbing Line Leakage';
    } else if (lower.contains('wash') ||
        lower.contains('drum') ||
        lower.contains('machine') ||
        lower.contains('appliance')) {
      categoryIcon = Icons.local_laundry_service_rounded;
      categoryName = 'Appliance Mechanical Fault';
    } else if (lower.contains('battery') || lower.contains('inverter')) {
      categoryIcon = Icons.battery_alert_rounded;
      categoryName = 'Inverter / Battery Terminal';
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.primaryDarkTeal.withOpacity(colors.isDark ? 0.7 : 0.2),
        border: Border.all(color: colors.copperGold.withOpacity(0.35)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background subtle diagnostic texture
          Positioned(
            right: -10,
            bottom: -10,
            child: Icon(
              categoryIcon,
              size: 72,
              color: colors.copperGold.withOpacity(0.08),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.copperGold.withOpacity(0.18),
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.copperGold.withOpacity(0.6)),
                ),
                child: Icon(categoryIcon, size: 22, color: colors.copperGold),
              ),
              const SizedBox(height: 6),
              Text(
                categoryName,
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Customer Uploaded Evidence',
                style: TextStyle(
                  color: colors.copperGold.withOpacity(0.9),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Opens an interactive full-screen preview dialog with pinch-to-zoom,
/// swipeable multi-photo gallery, and complete service request details.
void openProblemImagePreview({
  required BuildContext context,
  required JobRequestModel request,
  int initialIndex = 0,
}) {
  showDialog(
    context: context,
    barrierColor: Colors.black.withOpacity(0.92),
    builder: (dialogCtx) {
      return _ProblemImagePreviewDialog(
        request: request,
        initialIndex: initialIndex,
      );
    },
  );
}

class _ProblemImagePreviewDialog extends StatefulWidget {
  final JobRequestModel request;
  final int initialIndex;

  const _ProblemImagePreviewDialog({
    required this.request,
    required this.initialIndex,
  });

  @override
  State<_ProblemImagePreviewDialog> createState() =>
      _ProblemImagePreviewDialogState();
}

class _ProblemImagePreviewDialogState
    extends State<_ProblemImagePreviewDialog> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0,
        widget.request.images.isEmpty ? 0 : widget.request.images.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final req = widget.request;
    final images = req.images;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0A181C), // Deep Fixora Dark Teal
          borderRadius: BorderRadius.circular(20),
          border:
              Border.all(color: colors.copperGold.withOpacity(0.6), width: 1.4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.7),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Bar: Request & Photo Counter + Close Button
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF071216),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(19)),
                border: Border(
                  bottom: BorderSide(color: colors.border.withOpacity(0.4)),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: colors.copperGold.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: colors.copperGold),
                    ),
                    child: Text(
                      req.id,
                      style: TextStyle(
                        color: colors.copperGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Customer Problem Photo',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (images.isNotEmpty)
                          Text(
                            'Photo ${_currentIndex + 1} of ${images.length} • Pinch to zoom',
                            style: TextStyle(
                              color: colors.copperGold,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: Colors.white, size: 22),
                    splashRadius: 20,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Zoomable Interactive Image View
            Flexible(
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.45,
                  minHeight: 220,
                ),
                color: Colors.black,
                child: images.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.no_photography_outlined,
                                size: 48, color: colors.textSecondary),
                            const SizedBox(height: 10),
                            const Text(
                              'No Problem Image Uploaded',
                              style: TextStyle(
                                  color: Colors.white70,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      )
                    : Stack(
                        children: [
                          PageView.builder(
                            controller: _pageController,
                            itemCount: images.length,
                            onPageChanged: (idx) {
                              setState(() => _currentIndex = idx);
                            },
                            itemBuilder: (context, index) {
                              return InteractiveViewer(
                                minScale: 0.8,
                                maxScale: 4.5,
                                child: Center(
                                  child: ProblemImageWidget(
                                    imageSrc: images[index],
                                    fit: BoxFit.contain,
                                    width: double.infinity,
                                    height: double.infinity,
                                  ),
                                ),
                              );
                            },
                          ),

                          // Left Arrow (if multiple)
                          if (images.length > 1 && _currentIndex > 0)
                            Positioned(
                              left: 8,
                              top: 0,
                              bottom: 0,
                              child: Center(
                                child: InkWell(
                                  onTap: () {
                                    _pageController.previousPage(
                                      duration:
                                          const Duration(milliseconds: 250),
                                      curve: Curves.easeOut,
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.65),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                        Icons.chevron_left_rounded,
                                        color: Colors.white,
                                        size: 28),
                                  ),
                                ),
                              ),
                            ),

                          // Right Arrow (if multiple)
                          if (images.length > 1 &&
                              _currentIndex < images.length - 1)
                            Positioned(
                              right: 8,
                              top: 0,
                              bottom: 0,
                              child: Center(
                                child: InkWell(
                                  onTap: () {
                                    _pageController.nextPage(
                                      duration:
                                          const Duration(milliseconds: 250),
                                      curve: Curves.easeOut,
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.65),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                        Icons.chevron_right_rounded,
                                        color: Colors.white,
                                        size: 28),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ),

            // Multiple Thumbnail Selector Strip
            if (images.length > 1)
              Container(
                height: 52,
                padding:
                    const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                color: const Color(0xFF071216),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final isSel = i == _currentIndex;
                    return GestureDetector(
                      onTap: () {
                        _pageController.animateToPage(
                          i,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                        );
                      },
                      child: Container(
                        width: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSel ? colors.copperGold : Colors.white24,
                            width: isSel ? 2 : 1,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: ProblemImageWidget(
                              imageSrc: images[i], fit: BoxFit.cover),
                        ),
                      ),
                    );
                  },
                ),
              ),

            // Bottom Info Panel with all 6 details
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0C1F25),
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(19)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Product Name & Category
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.inventory_2_outlined,
                          color: colors.copperGold, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                                fontSize: 12.5, color: Colors.white),
                            children: [
                              TextSpan(
                                text: 'Product: ',
                                style: TextStyle(
                                    color: colors.copperGold,
                                    fontWeight: FontWeight.bold),
                              ),
                              TextSpan(
                                text: req.productName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                              TextSpan(
                                text: '  (${req.category})',
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Customer Name
                  Row(
                    children: [
                      Icon(Icons.person_pin_circle_outlined,
                          color: colors.copperGold, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                                fontSize: 12, color: Colors.white),
                            children: [
                              TextSpan(
                                text: 'Customer: ',
                                style: TextStyle(
                                    color: colors.copperGold,
                                    fontWeight: FontWeight.bold),
                              ),
                              TextSpan(
                                text: req.customerName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Problem Description
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.error_outline_rounded,
                          color: colors.copperGold, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RichText(
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            style: const TextStyle(
                                fontSize: 11.5, color: Colors.white),
                            children: [
                              TextSpan(
                                text: 'Problem: ',
                                style: TextStyle(
                                    color: colors.copperGold,
                                    fontWeight: FontWeight.bold),
                              ),
                              TextSpan(
                                text: req.reportedIssue,
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Location and Date/Time
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined,
                          color: colors.copperGold, size: 15),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          req.address,
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.access_time_rounded,
                          color: colors.copperGold, size: 14),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          req.requestedTime,
                          style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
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
