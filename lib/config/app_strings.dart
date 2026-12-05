/// 画面に表示する文字列 / User-facing strings shown in the app.
///
/// 文言を変えるときはここだけ直せばよい。
/// To change wording, edit only this file.
class AppStrings {
  AppStrings._();

  // ---- 共通 / Common ----
  static const String appTitle = 'GT7 Dashboard';
  static const String ok = 'OK';
  static const String cancel = 'Cancel';
  static const String menu = 'Menu';

  // ---- 入力欄 / Input fields ----
  static const String ipLabel = 'PS5 IP Address';
  static const String ipHint = 'ex: 192.168.0.50';
  static const String revWarningLabel = 'Rev Warning RPM';
  static const String revWarningHint = 'ex: 6800';
  static const String revWarningDisabledHint = 'Connect to GT7 first';

  // ---- ボタン / Buttons ----
  static const String startReceiving = 'Start Receiving';
  static const String stopReceiving = 'Stop Receiving';

  // ---- 単位付き表示 / Values with units ----
  static String rpm(double rpm) => '${rpm.toStringAsFixed(0)} RPM';
  static String hz(double rate) => '${rate.toStringAsFixed(1)} Hz';
  static String revWarningValue(int rpm) => '$revWarningLabel: $rpm';
  static String status(String status) => 'Status: $status';

  // ---- 接続ステータス / Connection status ----
  // 判定には statusTypeNotifier を使い、ここの文言には依存しないこと
  // Use statusTypeNotifier for logic; never match on these texts
  static const String statusIdle = 'IDLE';
  static const String statusStopped = 'IDLE: Listening stopped.';
  static const String statusClosed = 'Connection Closed.';
  static const String statusInvalidIp = 'ERROR: Invalid IP address format.';
  static String statusBinding(int port) => 'Binding to port $port...';
  static String statusBindFailed(int port, Object e) =>
      'ERROR: Failed to bind to port $port ($e)';
  static String statusListening(String ip) =>
      'Listening on $ip. Awaiting packets...';
  static String statusStreamFailed(Object error) =>
      'ERROR: Stream failed ($error). Please try restarting.';
  static String statusReceiving(String ip) => 'Receiving Data from $ip';
}
