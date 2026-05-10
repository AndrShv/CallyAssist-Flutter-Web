import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final bool accentTop;

  const GlassPanel({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 14,
    this.accentTop = false,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        padding: padding ?? const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          color: const Color(0x08FFFFFF),
          border: Border.all(
            color: const Color(0x16FFFFFF),
            width: 0.5,
          ),
        ),
        child: Stack(
          children: [
            if (accentTop)
              Positioned(
                top: -padding!.resolve(TextDirection.ltr).top ?? 14,
                left: 0,
                right: 0,
                height: 1,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Color(0x6600D4FF),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            child,
          ],
        ),
      ),
    );
  }
}