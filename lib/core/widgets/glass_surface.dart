import 'dart:ui';

import 'package:flutter/material.dart';

class GlassSurface extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final double blurSigma;
  final double fillOpacity;
  final Color? borderColor;
  final bool sageAccent;
  final bool softShadow;

  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.padding = EdgeInsets.zero,
    this.blurSigma = 24,
    this.fillOpacity = 0.68,
    this.borderColor,
    this.sageAccent = false,
    this.softShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = sageAccent
        ? [
            const Color(0xFFA3D9C9).withValues(alpha: 0.85),
            const Color(0xFF7BBDAA).withValues(alpha: 0.85),
          ]
        : [
            Colors.white.withValues(alpha: fillOpacity),
            const Color(0xFFF8F9F6).withValues(alpha: fillOpacity * 0.66),
          ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: softShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ]
            : const [],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              ),
              borderRadius: borderRadius,
              border: Border.all(
                color: borderColor ?? Colors.white.withValues(alpha: 0.9),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}