import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';

/// [AppButton] gorsel varyantlari.
enum AppButtonVariant {
  primary,
  secondary,
  ghost,
  destructive,
}

/// 48-52px dokunma alanli, haptik geri bildirimli ve yukleme durumlu
/// modern AstraLift aksiyon butonu.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.isFullWidth = false,
    this.minHeight = 50.0,
    this.radius = AppRadius.md,
    this.padding,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final bool isFullWidth;
  final double minHeight;
  final double radius;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = onPressed != null && !isLoading;
    final BorderRadius borderRadius = BorderRadius.circular(radius);
    final _ButtonPalette palette = _resolvePalette(context);
    final EdgeInsetsGeometry resolvedPadding = padding ??
        const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        );

    final Widget labelContent = Row(
      mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            size: 18,
            color: palette.foreground,
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppFonts.nunito(
              color: palette.foreground,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ),
      ],
    );

    final Widget body = Stack(
      alignment: Alignment.center,
      children: [
        Opacity(
          opacity: isLoading ? 0.0 : 1.0,
          child: labelContent,
        ),
        if (isLoading)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(palette.foreground),
            ),
          ),
      ],
    );

    return AnimatedOpacity(
      duration: AppDurations.fast,
      curve: AppDurations.standardCurve,
      opacity: isEnabled ? 1.0 : 0.55,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: minHeight,
          minWidth: isFullWidth ? double.infinity : 0,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.background,
            borderRadius: borderRadius,
            border: palette.border != null
                ? Border.all(
                    color: palette.border!,
                    width: AppColors.hairlineBorderWidth,
                  )
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: borderRadius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: isEnabled
                  ? () {
                      HapticFeedback.lightImpact();
                      onPressed?.call();
                    }
                  : null,
              borderRadius: borderRadius,
              splashColor: palette.foreground.withValues(alpha: 0.1),
              highlightColor: palette.foreground.withValues(alpha: 0.05),
              child: Padding(
                padding: resolvedPadding,
                child: body,
              ),
            ),
          ),
        ),
      ),
    );
  }

  _ButtonPalette _resolvePalette(BuildContext context) {
    switch (variant) {
      case AppButtonVariant.primary:
        return _ButtonPalette(
          background: context.primaryColor,
          foreground: context.onPrimaryColor,
        );
      case AppButtonVariant.secondary:
        return _ButtonPalette(
          background: context.cardColor,
          foreground: context.textColor,
          border: context.surfaceBorderColor,
        );
      case AppButtonVariant.ghost:
        return _ButtonPalette(
          background: Colors.transparent,
          foreground: context.textColor,
        );
      case AppButtonVariant.destructive:
        return _ButtonPalette(
          background: context.dangerColor.withValues(alpha: 0.14),
          foreground: context.dangerColor,
          border: context.dangerColor.withValues(alpha: 0.35),
        );
    }
  }
}

class _ButtonPalette {
  const _ButtonPalette({
    required this.background,
    required this.foreground,
    this.border,
  });

  final Color background;
  final Color foreground;
  final Color? border;
}
