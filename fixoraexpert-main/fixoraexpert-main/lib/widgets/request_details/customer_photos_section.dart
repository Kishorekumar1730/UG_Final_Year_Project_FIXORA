import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../models/job_request_model.dart';
import '../problem_image_viewer.dart';

class CustomerPhotosSection extends StatelessWidget {
  final JobRequestModel? request;
  final int count;
  final VoidCallback? onInspectPhoto1;
  final VoidCallback? onInspectPhoto2;

  const CustomerPhotosSection({
    super.key,
    this.request,
    this.count = 2,
    this.onInspectPhoto1,
    this.onInspectPhoto2,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = colors.isDark;

    final req = request;
    final images = req?.images ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  'CUSTOMER PHOTOS (${images.isNotEmpty ? images.length : (req != null ? 0 : count)})',
                  style: TextStyle(
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
            if (images.isNotEmpty)
              Row(
                children: [
                  Icon(
                    Icons.touch_app_outlined,
                    size: 12,
                    color: isDark ? colors.copperGold : const Color(0xFFC77A3B),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    'Tap to inspect',
                    style: TextStyle(
                      color:
                          isDark ? colors.copperGold : const Color(0xFFC77A3B),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 10),

        // If request is provided and has real uploaded images:
        if (req != null && images.isNotEmpty) ...[
          if (images.length == 1)
            GestureDetector(
              onTap: () => openProblemImagePreview(
                  context: context, request: req, initialIndex: 0),
              child: Container(
                height: 160,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: colors.copperGold.withOpacity(0.5), width: 1.3),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Stack(
                    children: [
                      ProblemImageWidget(
                        imageSrc: images.first,
                        height: 160,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.65)
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        bottom: 12,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              req.productName,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Problem issue photo • Tap to inspect full resolution',
                              style: TextStyle(
                                  color: colors.copperGold,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.75),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: colors.copperGold),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.zoom_in_rounded,
                                  size: 14, color: colors.copperGold),
                              const SizedBox(width: 4),
                              const Text('Inspect',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: 130,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: images.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, i) {
                  return GestureDetector(
                    onTap: () => openProblemImagePreview(
                        context: context, request: req, initialIndex: i),
                    child: Container(
                      width: 150,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: colors.copperGold.withOpacity(0.4),
                            width: 1.2),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Stack(
                          children: [
                            ProblemImageWidget(
                              imageSrc: images[i],
                              height: 130,
                              width: 150,
                              fit: BoxFit.cover,
                            ),
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withOpacity(0.6)
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 8,
                              bottom: 8,
                              child: Text(
                                'Photo ${i + 1} of ${images.length}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            Positioned(
                              right: 8,
                              bottom: 8,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.7),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.zoom_in,
                                    color: colors.copperGold, size: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ] else if (req != null && images.isEmpty) ...[
          // Clean Placeholder when no images uploaded
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: colors.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border.withOpacity(0.7)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.border.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.no_photography_outlined,
                    size: 22,
                    color: colors.textSecondary.withOpacity(0.8),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No Problem Image Uploaded',
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Customer did not attach photos with this request.',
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
          ),
        ] else ...[
          // Fallback legacy cards
          Row(
            children: [
              Expanded(
                child: _buildPhotoCard(
                  caption: 'Indoor coil inspection',
                  subtext: 'Appliance reference photo',
                  icon: Icons.filter_alt_outlined,
                  onTap: onInspectPhoto1,
                  isDark: isDark,
                  colors: colors,
                  variant: 1,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildPhotoCard(
                  caption: 'Unit condition',
                  subtext: 'Overview snapshot',
                  icon: Icons.compress_rounded,
                  onTap: onInspectPhoto2,
                  isDark: isDark,
                  colors: colors,
                  variant: 2,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildPhotoCard({
    required String caption,
    required String subtext,
    required IconData icon,
    VoidCallback? onTap,
    required bool isDark,
    required ThemeColors colors,
    required int variant,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: colors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border, width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(15)),
              child: SizedBox(
                height: 96,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: _PhotoPlaceholderPainter(
                        isDark: isDark,
                        accentColor: colors.copperGold,
                        variant: variant,
                      ),
                    ),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.35),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, size: 22, color: colors.copperGold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtext,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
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

class _PhotoPlaceholderPainter extends CustomPainter {
  final bool isDark;
  final Color accentColor;
  final int variant;

  _PhotoPlaceholderPainter({
    required this.isDark,
    required this.accentColor,
    required this.variant,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..color = isDark
          ? (variant == 1 ? const Color(0xFF0F1E22) : const Color(0xFF142427))
          : (variant == 1 ? const Color(0xFFE2E8F0) : const Color(0xFFCBD5E1));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final linePaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withOpacity(0.06)
      ..strokeWidth = 1.0;

    if (variant == 1) {
      for (double x = 4; x < size.width; x += 6) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
      }
    } else {
      for (double y = 4; y < size.height; y += 8) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
      }
      canvas.drawCircle(
        Offset(size.width * 0.5, size.height * 0.5),
        28,
        Paint()
          ..color = (isDark ? Colors.white : Colors.black).withOpacity(0.04)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PhotoPlaceholderPainter oldDelegate) => false;
}
