import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/services/auth_service.dart';
import 'package:astralift/core/services/database_service.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
import 'package:flutter/material.dart';

import '../../premium/premium_paywall_screen.dart';
import 'pr_story_generator_screen.dart';

class PrKutlamaDiyalogu extends StatelessWidget {
  final String hareketAdi;
  final double prKilo;

  const PrKutlamaDiyalogu({
    super.key,
    required this.hareketAdi,
    required this.prKilo,
  });

  Future<void> _hikayedePaylas(BuildContext context) async {
    final user = AuthService().currentUser;
    if (user == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const AppLoadingView(),
    );

    try {
      final profile = await DatabaseService().getUserProfile(user.uid);
      if (!context.mounted) return;
      Navigator.pop(context); // Close loading spinner

      final isPremium = profile?.isPremium ?? false;
      if (!isPremium) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PremiumPaywallScreen(uid: user.uid),
          ),
        );
        return;
      }

      Navigator.pop(context); // Close PR Celebration dialog

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PrStoryGeneratorScreen(
            hareketAdi: hareketAdi,
            prKilo: prKilo,
            userDisplayName:
                profile?.displayName ?? user.displayName ?? 'Sporcu',
            userRank: profile?.currentRank ?? 'Bronze 1',
            userPhotoUrl: profile?.photoUrl ?? user.photoUrl,
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context); // Close loading spinner
      final failure = AppFailure.fromException(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failure.message),
          backgroundColor: context.dangerColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final kiloStr = prKilo == prKilo.toInt()
        ? '${prKilo.toInt()} kg'
        : '$prKilo kg';
    final accentColor = context.warningColor;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: AppCard(
        radius: AppRadius.xxl,
        padding: const EdgeInsets.all(AppSpacing.xl),
        borderColor: accentColor.withValues(alpha: 0.45),
        borderWidth: 1.5,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accentColor.withValues(alpha: 0.14),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.35),
                  width: AppColors.hairlineBorderWidth,
                ),
              ),
              child: Icon(
                Icons.emoji_events_rounded,
                size: 32,
                color: accentColor,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'KİŞİSEL REKOR',
              textAlign: TextAlign.center,
              style: AppFonts.barlowCondensed(
                fontSize: 30,
                color: accentColor,
                letterSpacing: 2.5,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              hareketAdi,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.nunito(
                fontSize: 14,
                color: context.mutedTextColor,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                borderRadius: AppRadius.lgBorder,
                color: accentColor.withValues(alpha: 0.1),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.35),
                  width: AppColors.hairlineBorderWidth,
                ),
              ),
              child: Text(
                kiloStr,
                style: AppFonts.barlowCondensed(
                  fontSize: 40,
                  color: context.textColor,
                  letterSpacing: 1.8,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Tüm zamanların en ağır kaldırışı.',
              style: AppFonts.nunito(
                fontSize: 13,
                color: context.mutedTextColor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Hikayede Paylaş',
              icon: Icons.share_rounded,
              variant: AppButtonVariant.primary,
              isFullWidth: true,
              onPressed: () => _hikayedePaylas(context),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Kapat',
              variant: AppButtonVariant.ghost,
              isFullWidth: true,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
