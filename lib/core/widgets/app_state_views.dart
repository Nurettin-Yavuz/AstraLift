import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/widgets/app_button.dart';

/// Veri bulunamadiginda gosterilen sade ve nefes alan bos durum gorunumu.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    this.subtitle,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: AppRadius.mdBorder,
                  border: Border.all(
                    color: context.surfaceBorderColor,
                    width: AppColors.hairlineBorderWidth,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: context.mutedTextColor,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppFonts.nunito(
                  color: context.textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: AppFonts.nunito(
                    color: context.mutedTextColor,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
              ],
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: actionLabel!,
                  onPressed: onAction,
                  variant: AppButtonVariant.secondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Hata olustugunda gosterilen, tekrar dene aksiyonlu standart hata gorunumu.
class AppErrorState extends StatelessWidget {
  const AppErrorState({
    super.key,
    this.title = 'Bir sorun oluştu',
    this.message,
    this.retryLabel = 'Tekrar Dene',
    this.onRetry,
    this.icon = Icons.error_outline_rounded,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
  });

  final String title;
  final String? message;
  final String retryLabel;
  final VoidCallback? onRetry;
  final IconData icon;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final Color danger = context.dangerColor;

    return Center(
      child: SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: danger.withValues(alpha: 0.1),
                  borderRadius: AppRadius.mdBorder,
                  border: Border.all(
                    color: danger.withValues(alpha: 0.28),
                    width: AppColors.hairlineBorderWidth,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: danger,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppFonts.nunito(
                  color: context.textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              if (message != null && message!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: AppFonts.nunito(
                    color: context.mutedTextColor,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
              ],
              if (onRetry != null) ...[
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: retryLabel,
                  onPressed: onRetry,
                  icon: Icons.refresh_rounded,
                  variant: AppButtonVariant.secondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Temiz, dikkat dagitmayan merkezi yukleme gostergesi.
class AppLoadingView extends StatelessWidget {
  const AppLoadingView({
    super.key,
    this.message,
    this.indicatorSize = 26.0,
    this.strokeWidth = 2.4,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
  });

  final String? message;
  final double indicatorSize;
  final double strokeWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: indicatorSize,
              height: indicatorSize,
              child: CircularProgressIndicator(
                strokeWidth: strokeWidth,
                valueColor: AlwaysStoppedAnimation<Color>(context.primaryColor),
              ),
            ),
            if (message != null && message!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: AppFonts.nunito(
                  color: context.mutedTextColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
