import 'dart:ui';

import 'package:flutter/material.dart';

/// A polished, frosted glass surface implementing Apple-grade Liquid Glass
/// translucency with multi-stage ambient diffusion and subtle light reflections.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final double blurSigma;
  final double fillOpacity;
  final Color? borderColor;
  final bool sageAccent;
  final bool softShadow;
  final double borderWidth;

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
    this.borderWidth = 1.0,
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
            const Color(0xFFF8F9F6).withValues(alpha: fillOpacity * 0.72),
          ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: softShadow
            ? [
                BoxShadow(
                  color: const Color(0xFF1E293B).withValues(alpha: 0.07),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                  spreadRadius: 0,
                ),
                BoxShadow(
                  color: const Color(0xFF1E293B).withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                  spreadRadius: 0,
                ),
              ]
            : const [],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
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
                color: borderColor ?? Colors.white.withValues(alpha: 0.82),
                width: borderWidth,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
