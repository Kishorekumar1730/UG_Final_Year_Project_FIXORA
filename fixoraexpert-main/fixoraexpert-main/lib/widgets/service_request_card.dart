import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../models/job_request_model.dart';
import '../../models/technician_model.dart';
import '../services/app_localization.dart';
import 'problem_image_viewer.dart';

class ServiceRequestCard extends StatelessWidget {
  final JobRequestModel request;
  final TechnicianModel? technician;
  final VoidCallback onViewDetails;
  final VoidCallback onAccept;
  final VoidCallback? onReject;

  const ServiceRequestCard({
    super.key,
    required this.request,
    this.technician,
    required this.onViewDetails,
    required this.onAccept,
    this.onReject,
  });

  IconData _getServiceIcon(String category) {
    final cat = category.toLowerCase();
    if (cat.contains('elect') || cat.contains('wire')) {
      return Icons.bolt_rounded;
    }
    if (cat.contains('ac') || cat.contains('hvac') || cat.contains('cool')) {
      return Icons.ac_unit_rounded;
    }
    if (cat.contains('plumb') ||
        cat.contains('pipe') ||
        cat.contains('water')) {
      return Icons.water_drop_rounded;
    }
    if (cat.contains('appliance') ||
        cat.contains('wash') ||
        cat.contains('refrig')) {
      return Icons.home_repair_service_rounded;
    }
    return Icons.build_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isUrgent = request.urgency.toLowerCase() == 'high' ||
        request.urgency.toLowerCase() == 'emergency';

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            // Half & Half Mild Dual-Tone Apple Glass Gradient
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.isDark
                    ? const Color(0xFF0F3238).withOpacity(0.72) // Mild frosted deep teal half
                    : const Color(0xFFE2EEF0).withOpacity(0.85),
                colors.isDark
                    ? const Color(0xFF2E1C12).withOpacity(0.68) // Mild frosted warm copper half
                    : const Color(0xFFF8ECE2).withOpacity(0.85),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            // Specular Apple glass reflection edge
            border: Border.all(
              color: isUrgent
                  ? const Color(0xFFEF4444).withOpacity(0.85)
                  : Colors.white.withOpacity(colors.isDark ? 0.16 : 0.40),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(colors.isDark ? 0.38 : 0.08),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
              BoxShadow(
                color: colors.copperGold.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, -1),
              ),
            ],
          ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header Badge Row: Service Category, Priority & Estimated Price
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ConstrainedBox(
                      constraints:
                          BoxConstraints(maxWidth: constraints.maxWidth),
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          // Service Category Badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: colors.primaryDarkTeal
                                  .withOpacity(colors.isDark ? 0.6 : 0.2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: colors.copperGold.withOpacity(0.6)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(_getServiceIcon(request.category),
                                    color: colors.copperGold, size: 14),
                                const SizedBox(width: 5),
                                Text(
                                  request.category.toUpperCase(),
                                  style: TextStyle(
                                    color: colors.copperGold,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Priority Badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: isUrgent
                                  ? AppColors.error.withOpacity(0.2)
                                  : colors.border.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${"Priority: ".tr(context)}${request.urgency.tr(context)}',
                              style: TextStyle(
                                color: isUrgent
                                    ? AppColors.error
                                    : colors.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          // Request Status Badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: colors.copperGold.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: colors.copperGold.withOpacity(0.4),
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: colors.copperGold,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  request.status.tr(context),
                                  style: TextStyle(
                                    color: colors.copperGold,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Price Range
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        request.estimatedPrice,
                        style: TextStyle(
                          color: colors.copperGold,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          // 2. Product Name & Issue Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Name Tag (Bounded dynamically by parent constraints, zero overflow)
                LayoutBuilder(
                  builder: (context, constraints) {
                    return Container(
                      constraints:
                          BoxConstraints(maxWidth: constraints.maxWidth),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: colors.copperGold.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.inventory_2_outlined,
                              color: colors.copperGold, size: 13),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'Product: ${request.productName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              softWrap: false,
                              style: TextStyle(
                                color: colors.copperGold,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 6),
                // Issue Title
                Text(
                  request.title,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 3. Customer Problem Image / Gallery Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildProblemPhotoSection(context, colors),
          ),
          const SizedBox(height: 10),

          // 4. Customer Info & Problem Description Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.background.withOpacity(0.55),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border.withOpacity(0.6)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Customer Name & Rating
                  Row(
                    children: [
                      Icon(Icons.person_pin_circle_outlined,
                          color: colors.copperGold, size: 15),
                      const SizedBox(width: 6),
                      Expanded(
                        child: RichText(
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            style: TextStyle(
                                fontSize: 12, color: colors.textPrimary),
                            children: [
                              TextSpan(
                                text: 'Customer: ',
                                style: TextStyle(
                                    color: colors.copperGold,
                                    fontWeight: FontWeight.bold),
                              ),
                              TextSpan(
                                text: request.customerName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: colors.copperGold.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star,
                                color: Color(0xFFF59E0B), size: 12),
                            const SizedBox(width: 3),
                            Text(
                              request.customerRating.toStringAsFixed(1),
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Problem Description
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.notes_rounded,
                          color: colors.textSecondary, size: 14),
                      const SizedBox(width: 6),
                      Expanded(
                        child: RichText(
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            style: TextStyle(
                                fontSize: 11.5,
                                color: colors.textSecondary,
                                height: 1.3),
                            children: [
                              TextSpan(
                                text: 'Problem: ',
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              TextSpan(
                                text: request.reportedIssue,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 5. Location, Distance & Requested Timing
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.near_me_rounded,
                            color: colors.copperGold, size: 15),
                        const SizedBox(width: 6),
                        Text(
                          '${request.distance} away',
                          style: TextStyle(
                            color: colors.copperGold,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.textSecondary.withOpacity(0.5),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.directions_car_rounded,
                            color: colors.textSecondary, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          'Est. travel: ${request.estimatedTravelTime}',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Customer Location / Address
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.location_on_outlined,
                        color: colors.textSecondary, size: 15),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Location: "${request.address}"',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                // Request Date and Time
                Row(
                  children: [
                    Icon(Icons.access_time_rounded,
                        color: colors.textSecondary, size: 14),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Requested: ${request.requestedTime}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),
          Divider(color: colors.border.withOpacity(0.5), height: 1),

          // 6. Action Buttons: [ DECLINE ] [ VIEW DETAILS ] [ ACCEPT JOB ] (Apple iPhone Glass Buttons)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                // Optional DECLINE button if handler provided
                if (onReject != null) ...[
                  InkWell(
                    onTap: onReject,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 11),
                      decoration: BoxDecoration(
                        color: AppColors.error.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.error.withOpacity(0.4),
                          width: 1.1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.close_rounded,
                              color: AppColors.error, size: 15),
                          const SizedBox(width: 3),
                          Text(
                            'DECLINE'.tr(context),
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                // VIEW DETAILS: Apple Frosted Glass Button
                Expanded(
                  child: InkWell(
                    onTap: onViewDetails,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        color: colors.isDark
                            ? const Color(0xFF13383E).withOpacity(0.55)
                            : Colors.white.withOpacity(0.65),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withOpacity(colors.isDark ? 0.20 : 0.50),
                          width: 1.1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(colors.isDark ? 0.20 : 0.04),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'VIEW DETAILS'.tr(context),
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // ACCEPT JOB: Apple Liquid Glass Button with Specular Reflection
                Expanded(
                  child: InkWell(
                    onTap: onAccept,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFE6853A),
                            Color(0xFFBF6121),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.38),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFC76D2A).withOpacity(0.38),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                          BoxShadow(
                            color: Colors.black.withOpacity(0.20),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'ACCEPT JOB'.tr(context),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  ),
);
}

  /// Builds the thumbnail, multi-image horizontal gallery, or clean placeholder
  Widget _buildProblemPhotoSection(BuildContext context, ThemeColors colors) {
    final images = request.images;

    // Requirement 6: If no image is uploaded, show clean placeholder
    if (images.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: colors.background.withOpacity(0.35),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.border.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: colors.border.withOpacity(0.25),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.no_photography_outlined,
                size: 18,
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
                      color: colors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Customer did not attach photos with this request',
                    style: TextStyle(
                      color: colors.textSecondary.withOpacity(0.65),
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Single Image: Clear prominent thumbnail with tap to inspect
    if (images.length == 1) {
      return GestureDetector(
        onTap: () => openProblemImagePreview(
            context: context, request: request, initialIndex: 0),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: colors.copperGold.withOpacity(0.4), width: 1.2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Stack(
              children: [
                ProblemImageWidget(
                  imageSrc: images.first,
                  height: 120,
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
                          Colors.black.withOpacity(0.55),
                        ],
                      ),
                    ),
                  ),
                ),
                // Tap to Inspect Pill
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.75),
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: colors.copperGold.withOpacity(0.7)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.zoom_in_rounded,
                            size: 14, color: colors.copperGold),
                        const SizedBox(width: 4),
                        const Text(
                          'Tap to inspect',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                // Problem Photo Badge
                Positioned(
                  left: 8,
                  top: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: colors.primaryDarkTeal.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(6),
                      border:
                          Border.all(color: colors.copperGold.withOpacity(0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.photo_camera_rounded,
                            size: 12, color: colors.copperGold),
                        const SizedBox(width: 4),
                        Text(
                          'PROBLEM PHOTO',
                          style: TextStyle(
                            color: colors.copperGold,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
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
      );
    }

    // Requirement 5: Multiple Images in a Horizontal Gallery
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.photo_library_outlined,
                    size: 13, color: colors.copperGold),
                const SizedBox(width: 5),
                Text(
                  'PROBLEM PHOTOS (${images.length})',
                  style: TextStyle(
                    color: colors.copperGold,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            Text(
              'Tap any to inspect',
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: images.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              return GestureDetector(
                onTap: () => openProblemImagePreview(
                    context: context, request: request, initialIndex: i),
                child: Container(
                  width: 120,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.border.withOpacity(0.7)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Stack(
                      children: [
                        ProblemImageWidget(
                          imageSrc: images[i],
                          height: 100,
                          width: 120,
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
                                  Colors.black.withOpacity(0.45),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 5,
                          bottom: 5,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.75),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.zoom_in,
                                    size: 11, color: colors.copperGold),
                                const SizedBox(width: 2),
                                Text(
                                  '${i + 1}/${images.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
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
              );
            },
          ),
        ),
      ],
    );
  }
}
