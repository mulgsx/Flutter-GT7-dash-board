import 'dart:math' as math;

/// debugPrint 用のログ文字列 / Log strings for debugPrint.
///
/// 画面表示用の文字列は AppStrings にある。
/// User-facing strings live in AppStrings.
class LogMessages {
  LogMessages._();

  // ---- 復号 / Decryption ----
  static String packetTooShort(int length) =>
      '[ERROR] Packet length too short: $length';
  static String magicMismatch(int found, int expected) =>
      '[ERROR] Magic number check failed. '
      'Found: ${found.toRadixString(16).padLeft(8, '0')}, '
      'Expected: ${expected.toRadixString(16)}';
  static String decryptFailed(Object e) => '[ERROR] Decryption error: $e';

  // ---- IP 保存 / IP persistence ----
  static String ipLoaded(String ip) => '[LOG] Loaded IP from prefs: $ip';
  static String ipLoadFailed(Object e) =>
      '[ERROR] Failed to load IP from SharedPreferences: $e';
  static String ipSaved(String ip) => '[LOG] Saved IP to prefs: $ip';
  static String ipSaveFailed(Object e) =>
      '[ERROR] Failed to save IP to SharedPreferences: $e';

  // ---- 受信 / Receiving ----
  static String targetIpSet(String ip) => '[DEBUG] Target IP is set to: $ip';
  static String udpBound(int port) => '[LOG] UDP receiver bound to port $port';
  static String udpBindFailed(Object e) =>
      '[ERROR] Failed to bind UDP receiver: $e';
  static String streamFailed(Object? error) =>
      '[STREAM ERROR] UDP stream failed: $error';
  static const String streamClosed = '[STREAM DONE] UDP stream closed.';
  static const String listeningStopped = '[LOG] Listening stopped.';
  static const String datagramNull = '[DEBUG] Datagram is null.';
  static String wrongSourceIp(String received, String expected) =>
      '[DEBUG] Received packet from wrong IP: $received (Expected: $expected)';
  static String packetSize(int size) => '[DEBUG] Packet size: $size';
  static const String decryptedEmpty = '[DEBUG] Decrypted data is empty.';
  static String heartbeatFailed(Object e) => '[ERROR] Heartbeat failed: $e';

  // ---- ドリフト角の調査用 / Drift angle investigation ----
  // |v| が車速とほぼ同じなら速度の読み方は正しい。|q| が 1 付近ならクォータニオンとして読めている
  // If |v| ≈ speed, velocity is read correctly; if |q| ≈ 1, the rotation reads as a unit quaternion
  static String driftDebug({
    required double speedMs,
    required double vx,
    required double vy,
    required double vz,
    required double qx,
    required double qy,
    required double qz,
    required double qw,
    required double? angle,
  }) {
    String f(double v) => v.toStringAsFixed(3);
    final vNorm = math.sqrt(vx * vx + vy * vy + vz * vz);
    final qNorm = math.sqrt(qx * qx + qy * qy + qz * qz + qw * qw);
    return '[DRIFT] speed=${f(speedMs)}m/s |v|=${f(vNorm)} '
        'v=(${f(vx)}, ${f(vy)}, ${f(vz)}) '
        'q=(${f(qx)}, ${f(qy)}, ${f(qz)}, ${f(qw)}) |q|=${f(qNorm)} '
        'angle=${angle?.toStringAsFixed(1) ?? '--'}';
  }
}
