import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';

/// 1px ince kenarlikli (hairline border), golgesiz ve temiz yuzey karti.
///
/// Opsiyonel [onTap] verildiginde hafif dokunsal geri bildirim (haptic)
/// ve koselere kirpilmis ink tepkisi saglar.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.margin,
    this.radius = AppRadius.lg,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = AppColors.hairlineBorderWidth,
    this.gradient,
    this.enableHaptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final Gradient? gradient;
  final bool enableHaptic;

  @override
  Widget build(BuildContext context) {
    final BorderRadius borderRadius = BorderRadius.circular(radius);
    final Color resolvedBackground = backgroundColor ?? context.cardColor;
    final Color resolvedBorder = borderColor ?? context.surfaceBorderColor;
    final EdgeInsetsGeometry resolvedPadding =
        padding ?? AppSpacing.cardPadding;

    final Widget innerContent = Padding(
      padding: resolvedPadding,
      child: child,
    );

    final Widget interactiveBody = onTap != null
        ? Material(
            color: Colors.transparent,
            borderRadius: borderRadius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                if (enableHaptic) {
                  HapticFeedback.lightImpact();
                }
                onTap!();
              },
              borderRadius: borderRadius,
              splashColor: context.primaryColor.withValues(alpha: 0.08),
              highlightColor: context.textColor.withValues(alpha: 0.04),
              child: innerContent,
            ),
          )
        : ClipRRect(
            borderRadius: borderRadius,
            child: innerContent,
          );

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: gradient == null ? resolvedBackground : null,
        gradient: gradient,
        borderRadius: borderRadius,
        border: Border.all(
          color: resolvedBorder,
          width: borderWidth,
        ),
      ),
      child: interactiveBody,
    );
  }
}
