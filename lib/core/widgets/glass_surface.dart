import 'dart:ui';

import 'package:flutter/material.dart';

/// The four frosted surfaces used across the prototype.
enum GlassVariant {
  /// Standard panel: `glass-surface`.
  regular,

  /// Brighter, more opaque panel for content that sits on photos:
  /// `glass-surface-dense`.
  dense,

  /// Small chips and pills: `glass-pill`.
  pill,

  /// Sage-tinted surface for primary accents: `glass-sage`.
  sage,
}

/// A frosted glass surface matching the prototype's CSS gradients, borders,
/// blur strengths, and dual-layer shadows.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final GlassVariant variant;
  final double? blurSigma;
  final double? fillOpacity;
  final Color? borderColor;
  final bool sageAccent;
  final bool softShadow;
  final double borderWidth;

  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.padding = EdgeInsets.zero,
    this.variant = GlassVariant.regular,
    this.blurSigma,
    this.fillOpacity,
    this.borderColor,
    this.sageAccent = false,
    this.softShadow = true,
    this.borderWidth = 1.1,
  });

  GlassVariant get _variant => sageAccent ? GlassVariant.sage : variant;

  double get _blur {
    if (blurSigma != null) return blurSigma!;
    switch (_variant) {
      case GlassVariant.regular:
        return 22;
      case GlassVariant.dense:
        return 26;
      case GlassVariant.pill:
        return 16;
      case GlassVariant.sage:
        return 18;
    }
  }

  double get _fill {
    if (fillOpacity != null) return fillOpacity!;
    switch (_variant) {
      case GlassVariant.regular:
        return 0.74;
      case GlassVariant.dense:
        return 0.88;
      case GlassVariant.pill:
        return 0.78;
      case GlassVariant.sage:
        return 0.86;
    }
  }

  Color get _border {
    if (borderColor != null) return borderColor!;
    switch (_variant) {
      case GlassVariant.regular:
        return Colors.white.withValues(alpha: 0.88);
      case GlassVariant.dense:
        return Colors.white.withValues(alpha: 0.94);
      case GlassVariant.pill:
        return Colors.white.withValues(alpha: 0.88);
      case GlassVariant.sage:
        return Colors.white.withValues(alpha: 0.85);
    }
  }

  List<Color> get _gradient {
    const cream = Color(0xFFF9F8F5);
    switch (_variant) {
      case GlassVariant.regular:
        return [
          Colors.white.withValues(alpha: _fill),
          cream.withValues(alpha: _fill * 0.73),
        ];
      case GlassVariant.dense:
        return [
          Colors.white.withValues(alpha: _fill),
          cream.withValues(alpha: _fill * 0.86),
        ];
      case GlassVariant.pill:
        return [
          Colors.white.withValues(alpha: _fill),
          cream.withValues(alpha: _fill * 0.74),
        ];
      case GlassVariant.sage:
        return [
          const Color(0xFFA3D9C9).withValues(alpha: _fill),
          const Color(0xFF7BBDAA).withValues(alpha: _fill * 0.95),
        ];
    }
  }

  List<BoxShadow> get _shadows {
    if (!softShadow || _variant == GlassVariant.pill) return const [];
    if (_variant == GlassVariant.sage) return const [];
    const navy = Color(0xFF1E293B);
    if (_variant == GlassVariant.dense) {
      return [
        BoxShadow(
          color: navy.withValues(alpha: 0.08),
          blurRadius: 30,
          spreadRadius: -4,
          offset: const Offset(0, 12),
        ),
      ];
    }
    return [
      BoxShadow(
        color: navy.withValues(alpha: 0.06),
        blurRadius: 26,
        spreadRadius: -4,
        offset: const Offset(0, 10),
      ),
      BoxShadow(
        color: Colors.white.withValues(alpha: 0.5),
        blurRadius: 6,
        offset: const Offset(0, -1),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _gradient,
        ),
        borderRadius: borderRadius,
        border: Border.all(color: _border, width: borderWidth),
      ),
      child: child,
    );

    // Backdrop blur is expensive and meaningless when the surface is fully
    // opaque, so keep the filter for every translucent variant.
    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: _shadows,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: _blur, sigmaY: _blur),
          child: content,
        ),
      ),
    );
  }
}
