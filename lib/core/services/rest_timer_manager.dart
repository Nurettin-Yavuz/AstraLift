import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'notification_service.dart';

class RestTimerManager extends ChangeNotifier {
  static final RestTimerManager _instance = RestTimerManager._internal();
  factory RestTimerManager() => _instance;
  RestTimerManager._internal();

  Timer? _timer;
  int _remainingSeconds = 0;
  int _totalSeconds = 0;
  bool _isActive = false;
  String _exerciseName = '';
  String _kasGrubu = '';

  int get remainingSeconds => _remainingSeconds;
  int get totalSeconds => _totalSeconds;
  bool get isActive => _isActive;
  String get exerciseName => _exerciseName;
  String get kasGrubu => _kasGrubu;

  void startTimer(String exercise, String kasGrubu, int seconds) {
    _timer?.cancel();
    _exerciseName = exercise;
    _kasGrubu = kasGrubu;
    _totalSeconds = seconds;
    _remainingSeconds = seconds;
    _isActive = true;
    notifyListeners();

    // Schedule background notification
    NotificationService().scheduleRestTimerNotification(
      seconds: seconds,
      exerciseName: exercise,
    );

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        _remainingSeconds--;
        notifyListeners();
      } else {
        _onTimerComplete();
      }
    });
  }

  void stopTimer() {
    _timer?.cancel();
    _timer = null;
    _remainingSeconds = 0;
    _totalSeconds = 0;
    _isActive = false;
    _exerciseName = '';
    _kasGrubu = '';
    notifyListeners();

    // Cancel scheduled notification
    NotificationService().cancelRestTimerNotification();
  }

  void _onTimerComplete() {
    _timer?.cancel();
    _timer = null;
    _isActive = false;
    notifyListeners();

    // Trigger high-intensity vibration in the foreground
    HapticFeedback.vibrate();
    Future.delayed(const Duration(milliseconds: 300), () {
      HapticFeedback.vibrate();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
