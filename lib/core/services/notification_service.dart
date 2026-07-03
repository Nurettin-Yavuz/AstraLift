import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/user_profile.dart';
import '../utils/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  final List<String> _motivasyonSozleri = [
    'Her antrenman seni hedefine bir adım daha yaklaştırır.',
    'Disiplin, isteklerin ile başarıların arasındaki köprüdür.',
    'Bugün atacağın her adım, yarınki gücünü belirler.',
    'Başlamak için mükemmel olmak zorunda değilsin, ama mükemmel olmak için başlamalısın.',
    'Zorluklar seni yıldırmasın, hepsi seni güçlendiren basamaklardır.',
    'Kendine inan, yapabileceklerinin sınırı yoktur.',
    'Başarı, her gün tekrarlanan küçük çabaların toplamıdır.',
    'Bugünün acısı, yarının gücüdür.',
    'Sınırlarını aşmak için bugün harika bir gün.',
    'İstikrar, başarının en büyük anahtarıdır.',
  ];

  final List<String> _dinlenmeSozleri = [
    'Kaslar antrenmanda değil, dinlenirken büyür. İyi dinlenmeler!',
    'Vücudunu dinlendir, zihnini hazırla. Yarın daha güçlü döneceksin.',
    'Dinlenme günü, ilerlemenin en önemli parçalarından biridir. Keyfini çıkar.',
    'Bugün toparlanma ve enerji depolama zamanı. Yarın salonda görüşürüz!',
  ];

  final Map<String, int> _gunIndisleri = {
    'Pazartesi': 1,
    'Salı': 2,
    'Çarşamba': 3,
    'Perşembe': 4,
    'Cuma': 5,
    'Cumartesi': 6,
    'Pazar': 7,
  };

  Future<void> init() async {
    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    } catch (e) {
      AppLogger.warn('NOTIF', 'Europe/Istanbul timezone ayarlanamadı, yerel kullanılıyor', e);
    }

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsDarwin,
          macOS: initializationSettingsDarwin,
        );

    await _notificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        AppLogger.action('NOTIF', 'Bildirime tıklandı: ${response.payload}');
      },
    );
    AppLogger.success('NOTIF', 'Bildirim servisi başlatıldı');
  }

  Future<bool> requestPermissions() async {
    final bool? iosPermission = await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);

    final bool? androidPermission = await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    return (iosPermission ?? false) || (androidPermission ?? false);
  }

  Future<void> refreshWorkoutNotifications(UserProfile profile) async {
    try {
      await _notificationsPlugin.cancelAll();

      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool('notifications_enabled') ?? true;
      if (!enabled) {
        AppLogger.info('NOTIF', 'Bildirimler ayarlardan kapalı, planlama atlandı');
        return;
      }

      final Random random = Random();

      for (var entry in _gunIndisleri.entries) {
        final String gun = entry.key;
        final int dayIndex = entry.value;

        final List<String> kaslar = profile.antrenmanProgrami[gun] ?? [];
        int notificationId = dayIndex;

        if (kaslar.isNotEmpty) {
          final String title = 'SPOR VAKTİ!';
          final String bolgeler = kaslar.join(', ');
          final String motivasyon =
              _motivasyonSozleri[random.nextInt(_motivasyonSozleri.length)];
          final String body =
              'Bugün çalışılacak bölgeler: $bolgeler. $motivasyon';

          await _scheduleWeeklyNotification(
            id: notificationId,
            title: title,
            body: body,
            dayIndex: dayIndex,
            hour: 9,
            minute: 0,
          );
          AppLogger.info('NOTIF', 'Antrenman bildirimi planlandı: $gun 09:00 (ID: $notificationId)');
        } else {
          final String title = 'DİNLENME GÜNÜ';
          final String dinlenme =
              _dinlenmeSozleri[random.nextInt(_dinlenmeSozleri.length)];
          final String body = 'Bugün dinlenme günün. $dinlenme';

          await _scheduleWeeklyNotification(
            id: notificationId,
            title: title,
            body: body,
            dayIndex: dayIndex,
            hour: 12,
            minute: 0,
          );
          AppLogger.info('NOTIF', 'Dinlenme bildirimi planlandı: $gun 12:00 (ID: $notificationId)');
        }
      }
    } catch (e, st) {
      AppLogger.error('NOTIF', 'Bildirim planlama hatası', e, st);
    }
  }

  Future<void> showInstantTestNotification() async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'astralift_test_channel',
          'AstraLift Testleri',
          channelDescription: 'Anlık test bildirimleri.',
          importance: Importance.max,
          priority: Priority.high,
        );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _notificationsPlugin.show(
      id: 999,
      title: 'AstraLift',
      body: 'Bugün spor yapmayı unutma.',
      notificationDetails: details,
    );
  }

  Future<void> showTestVerificationCode(String email, String code) async {
    assert(() {
      // Debug-only helper; never expose OTP codes in production notifications.
      return true;
    }());
    if (!kDebugMode) return;
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'astralift_otp_channel',
          'AstraLift Doğrulama Kodları',
          channelDescription: 'Kayıt ve giriş doğrulama kodları.',
          importance: Importance.max,
          priority: Priority.high,
        );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _notificationsPlugin.show(
      id: 888,
      title: 'AstraLift Doğrulama Kodu',
      body: '$email için doğrulama kodunuz: $code',
      notificationDetails: details,
    );
  }

  Future<void> _scheduleWeeklyNotification({
    required int id,
    required String title,
    required String body,
    required int dayIndex,
    required int hour,
    required int minute,
  }) async {
    final tz.TZDateTime scheduledDate = _nextInstanceOfDayAndTime(
      dayIndex,
      hour,
      minute,
    );

    await _notificationsPlugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'astralift_reminders',
          'AstraLift Hatırlatıcıları',
          channelDescription:
              'Antrenman hatırlatıcı ve motivasyon bildirimleri.',
          importance: Importance.max,
          priority: Priority.high,
          styleInformation: BigTextStyleInformation(''),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  tz.TZDateTime _nextInstanceOfDayAndTime(int dayIndex, int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    while (scheduledDate.weekday != dayIndex || scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  Future<void> scheduleRestTimerNotification({
    required int seconds,
    required String exerciseName,
  }) async {
    try {
      await cancelRestTimerNotification();
      
      final scheduledDate = tz.TZDateTime.now(tz.local).add(Duration(seconds: seconds));

      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'astralift_rest_timer',
        'Dinlenme Sayacı',
        channelDescription: 'Setler arası dinlenme sayacı bildirimleri.',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      );

      const NotificationDetails details = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      await _notificationsPlugin.zonedSchedule(
        id: 777,
        title: 'Dinlenme Süresi Bitti! ⚡',
        body: '$exerciseName için dinlenme süreniz tamamlandı. Yeni sete geçebilirsiniz!',
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      AppLogger.info('NOTIF', 'Dinlenme sayacı bildirimi planlandı: $seconds sn');
    } catch (e, st) {
      AppLogger.error('NOTIF', 'Dinlenme sayacı bildirimi hatası', e, st);
    }
  }

  Future<void> cancelRestTimerNotification() async {
    try {
      await _notificationsPlugin.cancel(id: 777);
      AppLogger.info('NOTIF', 'Dinlenme sayacı bildirimi iptal edildi');
    } catch (e, st) {
      AppLogger.error('NOTIF', 'Dinlenme sayacı iptal hatası', e, st);
    }
  }
}
