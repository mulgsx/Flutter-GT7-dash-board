import 'package:flutter/painting.dart';

/// アプリ共通のカラーパレット / Shared color palette for the app.
class AppColors {
  AppColors._();

  static const Color statusReceiving = Color(0xFF4CAF50);
  static const Color statusError = Color(0xFFE53935);
  static const Color statusConnecting = Color(0xFFFB8C00);
  static const Color statusIdle = Color(0xFF9E9E9E);

  // ---- メーター（黒基調に白）/ Meter: white on black ----
  static const Color background = Color(0xFF000000);
  static const Color meter = Color(0xFFFFFFFF);
  // 目盛りの細線や、角度が出ていないときの針 / Minor ticks and the needle when no angle is available
  static const Color meterDim = Color(0x66FFFFFF);
}
