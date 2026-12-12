import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'glass_surface.dart';

/// The three diffused pastel blobs that sit behind every tab.
class AmbientBackdrop extends StatelessWidget {
  final Widget child;

  const AmbientBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppTheme.backgroundLight),
          const Positioned(
            left: -140,
            top: -130,
            child: _AmbientBlob(
              size: 340,
              color: Color(0xFFC6E2DA),
              opacity: 0.62,
            ),
          ),
          const Positioned(
            right: -150,
            top: 90,
            child: _AmbientBlob(
              size: 360,
              color: Color(0xFFEBE0D4),
              opacity: 0.66,
            ),
          ),
          const Positioned(
            right: -120,
            bottom: -170,
            child: _AmbientBlob(
              size: 340,
              color: Color(0xFFF4D3D6),
              opacity: 0.58,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _AmbientBlob extends StatelessWidget {
  final double size;
  final Color color;
  final double opacity;

  const _AmbientBlob({
    required this.size,
    required this.color,
    required this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 32, sigmaY: 32),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: opacity * 0.35),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.62, 1],
          ),
        ),
      ),
    );
  }
}

/// Upper-case kicker over a heavy title, used by all four tabs.
class TabHeader extends StatelessWidget {
  final String kicker;
  final String title;
  final List<Widget> actions;
  final double titleSize;
  final EdgeInsetsGeometry padding;

  const TabHeader({
    super.key,
    required this.kicker,
    required this.title,
    this.actions = const [],
    this.titleSize = 28,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 10),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  kicker.toUpperCase(),
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.navyDark,
                    fontSize: titleSize,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    height: 1.12,
                  ),
                ),
              ],
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(width: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  actions[i],
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 42pt frosted square used for the Discover header actions.
class GlassIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double size;
  final double iconSize;
  final bool showBadge;
  final Key? buttonKey;

  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 42,
    this.iconSize = 19,
    this.showBadge = false,
    this.buttonKey,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Tooltip(
          message: tooltip,
          child: GlassSurface(
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              key: buttonKey,
              borderRadius: BorderRadius.circular(20),
              onTap: onPressed,
              child: SizedBox(
                width: size,
                height: size,
                child: Icon(icon, size: iconSize, color: AppTheme.navyDark),
              ),
            ),
          ),
        ),
        if (showBadge)
          Positioned(
            top: -1,
            right: -1,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: AppTheme.sageDeep,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

/// Filter chip styled like the prototype's frosted pill buttons.
class SelectPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;

  const SelectPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: padding,
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.sageLight.withValues(alpha: 0.55)
              : Colors.white.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? AppTheme.sageDeep.withValues(alpha: 0.4)
                : Colors.white,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? AppTheme.navyDark : AppTheme.textSecondary,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}

/// 48×28 sage toggle matching the profile and filter sheets.
class GlassToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const GlassToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 48,
        height: 28,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: value
              ? AppTheme.sageDeep
              : const Color(0xFFCBD5E1).withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(999),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.navyDark.withValues(alpha: 0.18),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small status chip used in cards and sheets.
class SoftBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;
  final FontWeight weight;
  final double fontSize;

  const SoftBadge({
    super.key,
    required this.label,
    this.color = AppTheme.sageDeep,
    this.background = const Color(0x59A3D9C9),
    this.weight = FontWeight.w700,
    this.fontSize = 10.5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: weight,
          height: 1.15,
        ),
      ),
    );
  }
}

/// Floating bottom sheet card: 12pt margins, 30pt radius, dense glass.
class GlassSheetCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double maxHeightFactor;
  final bool scrollable;

  const GlassSheetCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.maxHeightFactor = 0.82,
    this.scrollable = true,
  });

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * maxHeightFactor;
    final content = scrollable
        ? SingleChildScrollView(
            child: child,
          )
        : child;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: GlassSurface(
          variant: GlassVariant.dense,
          borderRadius: BorderRadius.circular(30),
          padding: padding,
          child: content,
        ),
      ),
    );
  }
}

/// 40×4 grab handle shown at the top of sheets.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: const Color(0xFF94A3B8).withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

/// Frosted card used for empty and error states.
class GlassMessageCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final Color iconColor;

  const GlassMessageCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.iconColor = AppTheme.sageDeep,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: GlassSurface(
          borderRadius: BorderRadius.circular(28),
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.sageLight.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, size: 24, color: iconColor),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.navyDark,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
              if (action != null) ...[
                const SizedBox(height: 20),
                SizedBox(width: double.infinity, child: action!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Primary sage action sized to the prototype's 50pt buttons.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Key? buttonKey;
  final Widget? leading;
  final bool loading;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.buttonKey,
    this.leading,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      key: buttonKey,
      onPressed: loading ? null : onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (loading)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          else if (leading != null) ...[
            leading!,
            const SizedBox(width: 6),
          ],
          Text(label),
        ],
      ),
    );
  }
}
