import 'package:flutter/material.dart';
import 'fixora_buttons.dart';

/// Legacy compatibility button delegating to [FixoraPrimaryButton].
class AmbientButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final Color glowColor;
  final bool isLoading;

  const AmbientButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.glowColor = const Color(0xFFFF6B2C),
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FixoraPrimaryButton(
        label: text,
        isLoading: isLoading,
        onPressed: onPressed,
      ),
    );
  }
}
