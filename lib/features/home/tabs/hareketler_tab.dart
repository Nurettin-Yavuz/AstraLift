import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import '../../../core/services/auth_service.dart';

import '../../../core/constants/exercise_library.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/models/exercise_log.dart';
import '../../../core/services/database_service.dart';
import '../../../core/theme/app_theme.dart';
import '../widgets/egzersiz_log_modal.dart';
import '../widgets/exercise_icon.dart';

class HareketlerTab extends StatefulWidget {
  final UserProfile? profile;
  const HareketlerTab({super.key, this.profile});

  @override
  State<HareketlerTab> createState() => _HareketlerTabState();
}

class _HareketlerTabState extends State<HareketlerTab> {
  late String _secilenGun;
  String _searchQuery = '';
  String _secilenKasGrubu = 'Program';
  final _searchController = TextEditingController();
  final DatabaseService _dbService = DatabaseService();

  @override
  void initState() {
    super.initState();
    _secilenGun = ExerciseLibrary.bugunAdi();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> _gunKaslari(String gun) {
    if (widget.profile == null) return [];
    return widget.profile!.antrenmanProgrami[gun] ?? [];
  }

  String get _uid =>
      widget.profile?.uid ?? AuthService().currentUser?.uid ?? '';

  bool _isHareketSecili(String ad) {
    if (widget.profile == null) return true;
    return widget.profile!.seciliHareketler.contains(ad);
  }

  Future<void> _toggleSecim(String ad) async {
    if (widget.profile == null) return;
    try {
      await _dbService.toggleExerciseSelection(
        _uid,
        ad,
        widget.profile!.seciliHareketler,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Seçim güncellenirken bir hata oluştu.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> _getFilteredExercises() {
    return ExerciseLibrary.filterExercises(
      searchQuery: _searchQuery,
      secilenKasGrubu: _secilenKasGrubu,
      secilenGun: _secilenGun,
      gunKaslari: _gunKaslari(_secilenGun),
      isHareketSecili: _isHareketSecili,
    );
  }

  void _kiloGir(String hareket, String kasGrubu) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: EgzersizLogModal(
          hareketAdi: hareket,
          kasGrubu: kasGrubu,
          uid: _uid,
        ),
      ),
    );
  }

  Widget _kasChip(String kas) {
    final secili = _secilenKasGrubu == kas;
    final primaryRenk = context.primaryColor;
    return GestureDetector(
      onTap: () => setState(() => _secilenKasGrubu = kas),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: secili
              ? primaryRenk
              : primaryRenk.withValues(alpha: 0.1),
          border: Border.all(
            color: secili
                ? primaryRenk
                : primaryRenk.withValues(alpha: 0.3),
          ),
        ),
        child: Center(
          child: Text(
            kas.toUpperCase(),
            style: AppFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: secili ? Colors.white : primaryRenk,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: context.cardColor,
          padding: EdgeInsets.fromLTRB(
            20,
            MediaQuery.of(context).padding.top + 20,
            20,
            12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HAREKETLER',
                style: AppFonts.barlowCondensed(
                  fontSize: 30,
                  color: context.textColor,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: context.textColor05,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.textColor10),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: AppFonts.nunito(color: context.textColor, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Egzersiz ara...',
                    hintStyle:
                        AppFonts.nunito(color: context.textColor30, fontSize: 14),
                    prefixIcon:
                        Icon(Icons.search_rounded, color: context.textColor30),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear_rounded,
                                color: context.textColor30),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_searchQuery.isEmpty)
          Container(
            color: context.cardColor,
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: ExerciseLibrary.kasFiltreleri
                    .map(_kasChip)
                    .toList(),
              ),
            ),
          ),
        if (_searchQuery.isEmpty && _secilenKasGrubu == 'Program')
          Container(
            color: context.cardColor,
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              height: 48,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: ExerciseLibrary.gunler.length,
                itemBuilder: (_, i) {
                  final gun = ExerciseLibrary.gunler[i];
                  final secili = gun == _secilenGun;
                  final buGundeKasVar = _gunKaslari(gun).isNotEmpty;
                  final secRenk = context.secondaryColor;
                  return GestureDetector(
                    onTap: () => setState(() => _secilenGun = gun),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: secili
                            ? secRenk
                            : (buGundeKasVar
                                ? secRenk.withValues(alpha: 0.1)
                                : Colors.transparent),
                        border: Border.all(
                          color: secili
                              ? secRenk
                              : (buGundeKasVar
                                  ? secRenk.withValues(alpha: 0.3)
                                  : context.textColor12),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          gun.substring(0, 3).toUpperCase(),
                          style: AppFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: secili
                                ? Colors.white
                                : (buGundeKasVar
                                    ? secRenk
                                    : context.textColor30),
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        Expanded(
          child: StreamBuilder<List<ExerciseLog>>(
            stream: _dbService.streamDailyExerciseLogs(_uid, DateTime.now()),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return Center(
                  child: CircularProgressIndicator(color: context.secondaryColor),
                );
              }

              final loggedMap = <String, ExerciseLog>{};
              if (snapshot.hasData) {
                for (final log in snapshot.data!) {
                  loggedMap[log.hareketAdi] = log;
                }
              }

              final hareketListesi = _getFilteredExercises();

              if (hareketListesi.isEmpty) {
                final programdaAktifYok = _secilenKasGrubu == 'Program' &&
                    _searchQuery.isEmpty &&
                    _gunKaslari(_secilenGun).isNotEmpty;

                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.hotel_rounded, size: 48, color: context.textColor38),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'EGZERSİZ BULUNAMADI'
                              : (programdaAktifYok
                                  ? 'HAREKET SEÇİLMEDİ'
                                  : 'DİNLENME GÜNÜ'),
                          style: AppFonts.barlowCondensed(
                            fontSize: 24,
                            color: context.textColor54,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'Farklı bir kelime aramayı dene.'
                              : (programdaAktifYok
                                  ? 'Bu günün kas grupları için kütüphaneden yıldız ikonuna dokunarak hareket ekle.'
                                  : 'Kaslar uyurken büyür.'),
                          style: AppFonts.nunito(
                            fontSize: 13,
                            color: context.textColor30,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery.of(context).padding.bottom + 80,
                ),
                children: _buildExerciseList(hareketListesi, loggedMap),
              );
            },
          ),
        ),
      ],
    );
  }

  List<Widget> _buildExerciseList(
    List<Map<String, dynamic>> hareketListesi,
    Map<String, ExerciseLog> loggedMap,
  ) {
    final widgets = <Widget>[];
    String? oncekiKas;

    for (final hareket in hareketListesi) {
      final kas = hareket['kas'] as String;
      final ad = hareket['ad'] as String;
      final log = loggedMap[ad];
      final starred = _isHareketSecili(ad);

      if (kas != oncekiKas) {
        if (oncekiKas != null) widgets.add(const SizedBox(height: 8));
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10, top: 4),
            child: Text(
              kas.toUpperCase(),
              style: AppFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: context.primaryColor,
                letterSpacing: 2,
              ),
            ),
          ),
        );
        oncekiKas = kas;
      }

      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: log != null
                ? context.secondaryColor.withValues(alpha: 0.08)
                : context.cardColor,
            border: Border.all(
              color: log != null
                  ? context.secondaryColor.withValues(alpha: 0.3)
                  : context.textColor05,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: () => _kiloGir(ad, kas),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    ExerciseIcon(kasGrubu: kas),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ad,
                            style: AppFonts.nunito(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: context.textColor,
                            ),
                          ),
                          Text(
                            log != null
                                ? '${log.setler.length} Set Kaydedildi ✓'
                                : 'Set girmek için dokun',
                            style: AppFonts.nunito(
                              fontSize: 12,
                              color: log != null
                                  ? context.secondaryColor
                                  : context.textColor24,
                              fontWeight: log != null
                                  ? FontWeight.w500
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (log != null)
                      Icon(
                        Icons.check_circle_rounded,
                        color: context.secondaryColor,
                        size: 22,
                      ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => _toggleSecim(ad),
                      child: Icon(
                        starred
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color:
                            starred ? const Color(0xFFFFD600) : context.textColor24,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return widgets;
  }
}
