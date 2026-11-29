import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Unified FIXORA Customer App brand logo widget.
/// Renders the crisp transparent FIXORA shield-wrench-AI emblem with optional
/// ambient glow and full typography lockup.
class FixoraBrandLogo extends StatelessWidget {
  final double size;
  final bool showGlow;
  final bool showWordmark;
  final bool showTagline;

  const FixoraBrandLogo({
    super.key,
    this.size = 96.0,
    this.showGlow = true,
    this.showWordmark = false,
    this.showTagline = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: showGlow
                ? [
                    BoxShadow(
                      color: const Color(0xFFFF5A00).withValues(alpha: 0.24),
                      blurRadius: size * 0.42,
                      spreadRadius: size * 0.04,
                    ),
                    BoxShadow(
                      color: const Color(0xFF00E5FF).withValues(alpha: 0.14),
                      blurRadius: size * 0.55,
                      offset: const Offset(4, 4),
                    ),
                  ]
                : null,
          ),
          child: Image.asset(
            'assets/images/fixora_emblem.png',
            width: size,
            height: size,
            fit: BoxFit.contain,
          ),
        ),
        if (showWordmark) ...[
          SizedBox(height: size * 0.14),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFFFB27A),
                Color(0xFFFF5A00),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(bounds),
            child: Text(
              'FIXORA',
              style: GoogleFonts.outfit(
                fontSize: (size * 0.34).clamp(20.0, 38.0),
                fontWeight: FontWeight.w800,
                letterSpacing: 6.5,
                color: Colors.white,
              ),
            ),
          ),
        ],
        if (showTagline) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF00E5FF).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF00E5FF).withValues(alpha: 0.28),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.bolt_rounded,
                  size: 13,
                  color: Color(0xFF00E5FF),
                ),
                const SizedBox(width: 5),
                Text(
                  'AI-POWERED HOME & AUTO CARE',
                  style: GoogleFonts.outfit(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.8,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
