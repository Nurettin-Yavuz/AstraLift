class UserProfile {
  final String uid;
  final String email;
  final String displayName;
  final double boy;
  final double kilo;
  final int sporGunu;
  final String currentRank;
  final bool isProfileCompleted;
  final DateTime? joinedAt;
  final Map<String, List<String>> antrenmanProgrami;

  /// Giriş yöntemi: 'email', 'google', 'apple'
  final String loginProvider;
  final bool isEmailVerified;
  final List<String> seciliHareketler;
  final String? photoUrl;
  final bool isPremium;

  // ── Sezon & Rütbe Alanları ──
  /// Aktif sezon ID (ör: "2026-S1")
  final String currentSeason;
  /// Bu sezonki toplam hacim (kg × tekrar toplamı)
  final double currentSeasonVolume;
  /// Tüm zamanların en yüksek rütbesi
  final String peakRank;
  /// Bir önceki sezonun son rütbesi
  final String previousSeasonRank;

  // ── Optimizasyon Alanları (Streak & Haftalık Hacim) ──
  final int streakCount;
  final DateTime? lastWorkoutDate;
  final double weeklyVolume;
  final int weeklySetsCount;
  final String lastActiveWeek;

  UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    this.boy = 0.0,
    this.kilo = 0.0,
    this.sporGunu = 3,
    this.currentRank = 'Bronze 1',
    this.isProfileCompleted = false,
    this.joinedAt,
    this.antrenmanProgrami = const {},
    this.loginProvider = 'email',
    this.isEmailVerified = false,
    this.seciliHareketler = const [],
    this.photoUrl,
    this.currentSeason = '',
    this.currentSeasonVolume = 0.0,
    this.peakRank = 'Bronze 1',
    this.previousSeasonRank = '',
    this.streakCount = 0,
    this.lastWorkoutDate,
    this.weeklyVolume = 0.0,
    this.weeklySetsCount = 0,
    this.lastActiveWeek = '',
    this.isPremium = false,
  });

  // Convert to Map (uses snake_case for Supabase compatibility)
  Map<String, dynamic> toMap() {
    return {
      'id': uid,
      'email': email,
      'display_name': displayName,
      'boy': boy,
      'kilo': kilo,
      'spor_gunu': sporGunu,
      'current_rank': currentRank,
      'is_profile_completed': isProfileCompleted,
      'joined_at': joinedAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
      'antrenman_programi': antrenmanProgrami,
      'login_provider': loginProvider,
      'is_email_verified': isEmailVerified,
      'secili_hareketler': seciliHareketler,
      'photo_url': photoUrl,
      // Sezon alanları
      'current_season': currentSeason,
      'current_season_volume': currentSeasonVolume,
      'peak_rank': peakRank,
      'previous_season_rank': previousSeasonRank,
      // Optimizasyon alanları
      'streak_count': streakCount,
      'last_workout_date': lastWorkoutDate?.toIso8601String(),
      'weekly_volume': weeklyVolume,
      'weekly_sets_count': weeklySetsCount,
      'last_active_week': lastActiveWeek,
      'is_premium': isPremium,
    };
  }

  // Create from Map/Snapshot (supports both camelCase and snake_case)
  factory UserProfile.fromMap(Map<String, dynamic> map) {
    final programRaw = (map['antrenman_programi'] ?? map['antrenmanProgrami']) as Map<String, dynamic>?;
    final Map<String, List<String>> programParsed = {};
    if (programRaw != null) {
      programRaw.forEach((key, value) {
        if (value is List) {
          programParsed[key] = List<String>.from(value);
        } else {
          programParsed[key] = [];
        }
      });
    }

    final seciliRaw = (map['secili_hareketler'] ?? map['seciliHareketler']) as List?;
    final List<String> seciliParsed =
        seciliRaw != null ? List<String>.from(seciliRaw) : const [];

    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is String) return DateTime.tryParse(val);
      if (val is DateTime) return val;
      return null;
    }

    return UserProfile(
      uid: map['id'] ?? map['uid'] ?? '',
      email: map['email'] ?? '',
      displayName: map['display_name'] ?? map['displayName'] ?? '',
      boy: (map['boy'] as num?)?.toDouble() ?? 0.0,
      kilo: (map['kilo'] as num?)?.toDouble() ?? 0.0,
      sporGunu: map['spor_gunu'] ?? map['sporGunu'] as int? ?? 3,
      currentRank: map['current_rank'] ?? map['currentRank'] ?? 'Bronze 1',
      isProfileCompleted: map['is_profile_completed'] ?? map['isProfileCompleted'] ?? false,
      joinedAt: parseDate(map['joined_at'] ?? map['joinedAt']),
      antrenmanProgrami: programParsed,
      loginProvider: map['login_provider'] ?? map['loginProvider'] ?? 'email',
      isEmailVerified: map['is_email_verified'] ?? map['isEmailVerified'] ?? false,
      seciliHareketler: seciliParsed,
      photoUrl: map['photo_url'] ?? map['photoUrl'] as String?,
      // Sezon alanları
      currentSeason: map['current_season'] ?? map['currentSeason'] as String? ?? '',
      currentSeasonVolume:
          (map['current_season_volume'] ?? map['currentSeasonVolume'] as num?)?.toDouble() ?? 0.0,
      peakRank: map['peak_rank'] ?? map['peakRank'] as String? ?? 'Bronze 1',
      previousSeasonRank: map['previous_season_rank'] ?? map['previousSeasonRank'] as String? ?? '',
      // Optimizasyon alanları
      streakCount: map['streak_count'] ?? map['streakCount'] as int? ?? 0,
      lastWorkoutDate: parseDate(map['last_workout_date'] ?? map['lastWorkoutDate']),
      weeklyVolume: (map['weekly_volume'] ?? map['weeklyVolume'] as num?)?.toDouble() ?? 0.0,
      weeklySetsCount: map['weekly_sets_count'] ?? map['weeklySetsCount'] as int? ?? 0,
      lastActiveWeek: map['last_active_week'] ?? map['lastActiveWeek'] as String? ?? '',
      isPremium: map['is_premium'] ?? map['isPremium'] as bool? ?? false,
    );
  }

  // CopyWith helper method
  UserProfile copyWith({
    String? uid,
    String? email,
    String? displayName,
    double? boy,
    double? kilo,
    int? sporGunu,
    String? currentRank,
    bool? isProfileCompleted,
    DateTime? joinedAt,
    Map<String, List<String>>? antrenmanProgrami,
    String? loginProvider,
    bool? isEmailVerified,
    List<String>? seciliHareketler,
    String? photoUrl,
    String? currentSeason,
    double? currentSeasonVolume,
    String? peakRank,
    String? previousSeasonRank,
    int? streakCount,
    DateTime? lastWorkoutDate,
    double? weeklyVolume,
    int? weeklySetsCount,
    String? lastActiveWeek,
    bool? isPremium,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      boy: boy ?? this.boy,
      kilo: kilo ?? this.kilo,
      sporGunu: sporGunu ?? this.sporGunu,
      currentRank: currentRank ?? this.currentRank,
      isProfileCompleted: isProfileCompleted ?? this.isProfileCompleted,
      joinedAt: joinedAt ?? this.joinedAt,
      antrenmanProgrami: antrenmanProgrami ?? this.antrenmanProgrami,
      loginProvider: loginProvider ?? this.loginProvider,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
      seciliHareketler: seciliHareketler ?? this.seciliHareketler,
      photoUrl: photoUrl ?? this.photoUrl,
      currentSeason: currentSeason ?? this.currentSeason,
      currentSeasonVolume: currentSeasonVolume ?? this.currentSeasonVolume,
      peakRank: peakRank ?? this.peakRank,
      previousSeasonRank: previousSeasonRank ?? this.previousSeasonRank,
      streakCount: streakCount ?? this.streakCount,
      lastWorkoutDate: lastWorkoutDate ?? this.lastWorkoutDate,
      weeklyVolume: weeklyVolume ?? this.weeklyVolume,
      weeklySetsCount: weeklySetsCount ?? this.weeklySetsCount,
      lastActiveWeek: lastActiveWeek ?? this.lastActiveWeek,
      isPremium: isPremium ?? this.isPremium,
    );
  }
}
