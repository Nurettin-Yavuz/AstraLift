import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/database_service.dart';
import 'pr_story_generator_screen.dart';
import '../../premium/premium_paywall_screen.dart';

class PrKutlamaDiyalogu extends StatelessWidget {
  final String hareketAdi;
  final double prKilo;

  const PrKutlamaDiyalogu({
    super.key,
    required this.hareketAdi,
    required this.prKilo,
  });

  void _hikayedePaylas(BuildContext context) async {
    final user = AuthService().currentUser;
    if (user == null) return;

    // Show loading spinner
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(
        child: CircularProgressIndicator(color: Color(0xFFFFD600)),
      ),
    );

    try {
      final profile = await DatabaseService().getUserProfile(user.uid);
      if (context.mounted) {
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
              userDisplayName: profile?.displayName ?? user.displayName ?? 'Sporcu',
              userRank: profile?.currentRank ?? 'Bronze 1',
              userPhotoUrl: profile?.photoUrl ?? user.photoUrl,
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading spinner
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Profil bilgileri alınırken hata oluştu: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final kiloStr = prKilo == prKilo.toInt()
        ? '${prKilo.toInt()} kg'
        : '$prKilo kg';

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A1A35), Color(0xFF0D0D1A)],
          ),
          border: Border.all(
            color: const Color(0xFFFFD600).withValues(alpha: 0.5),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFD600).withValues(alpha: 0.2),
              blurRadius: 30,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events_rounded, size: 60, color: Color(0xFFFFD600)),
            const SizedBox(height: 12),
            Text(
              'KİŞİSEL REKOR!',
              style: AppFonts.barlowCondensed(
                fontSize: 32,
                color: const Color(0xFFFFD600),
                letterSpacing: 3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hareketAdi,
              style: AppFonts.nunito(
                fontSize: 14,
                color: Colors.white54,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: const Color(0xFFFFD600).withValues(alpha: 0.1),
                border: Border.all(
                  color: const Color(0xFFFFD600).withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                kiloStr,
                style: AppFonts.barlowCondensed(
                  fontSize: 40,
                  color: Colors.white,
                  letterSpacing: 2,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Tüm zamanların en ağır kaldırışı!',
              style: AppFonts.nunito(
                fontSize: 13,
                color: Colors.white38,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            // Paylaş Butonu
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _hikayedePaylas(context),
                icon: const Icon(Icons.share_rounded, color: Colors.black, size: 18),
                label: Text(
                  'HİKAYEDE PAYLAŞ',
                  style: AppFonts.barlowCondensed(
                    fontSize: 18,
                    letterSpacing: 2,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD600),
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 8,
                  shadowColor: const Color(0xFFFFD600).withValues(alpha: 0.3),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Kapat Butonu
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white60,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  'KAPAT',
                  style: AppFonts.barlowCondensed(
                    fontSize: 16,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
