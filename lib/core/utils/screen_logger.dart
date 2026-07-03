import 'package:flutter/material.dart';
import 'app_logger.dart';

/// StatefulWidget ekranlarına otomatik açılış/kapanış logu ekler.
///
/// Kullanım:
/// ```dart
/// class _FooState extends State<Foo> with ScreenLogger {
///   @override
///   String get screenTag => 'FooEkrani';
/// }
/// ```
mixin ScreenLogger<T extends StatefulWidget> on State<T> {
  String get screenTag;

  @override
  void initState() {
    super.initState();
    AppLogger.screen(screenTag, 'Açıldı');
  }

  @override
  void dispose() {
    AppLogger.screen(screenTag, 'Kapatıldı');
    super.dispose();
  }
}
