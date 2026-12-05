import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'screens/telemetry_screen.dart';
import 'theme/app_colors.dart';
import 'services/gt7_telemetry_service.dart';

// アプリの入口。画面設定（全画面・スリープ無効・横向き固定）をしてから起動する
// App entry point: configures the display (fullscreen, no sleep, landscape) before launching
void main() {
  // runApp() より前に SystemChrome を使うため先にバインディングを初期化する
  // Must be called before SystemChrome since runApp() hasn't initialized the binding yet
  WidgetsFlutterBinding.ensureInitialized();

  // バーを透明にしてコンテンツを画面端まで広げる / Make bars transparent to extend content to screen edges
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent, // 透明 / transparent
      systemNavigationBarColor: Colors.transparent, // 透明 / transparent
    ),
  );

  // システムバーを非表示にして表示領域を最大化する / Hide system bars to maximize display area
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  // 走行中にダッシュボードとして常時表示するため、画面が自動スリープしないようにする
  // Keep the screen awake while the app is running, since it's used as an always-on dashboard
  WakelockPlus.enable();

  // GT7 は横向きのゲームなのでダッシュボードも横向きに固定する / Lock to landscape to match GT7's orientation
  // 向き設定の完了を待ってから起動する / Launch only after orientation lock is applied
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]).then((_) {
    runApp(const GT7DashboardApp());
  });
}

/// アプリ全体のルート。MaterialApp を作り、最初の画面を指定する
/// Root of the app: builds the MaterialApp and sets the first screen
class GT7DashboardApp extends StatelessWidget {
  const GT7DashboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // 黒基調にする。Drawer やダイアログも暗い配色になる
      // Black-based theme; the drawer and dialogs follow the dark palette too
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        appBarTheme: const AppBarTheme(backgroundColor: AppColors.background),
      ),
      home: const TelemetryAppScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

/// GT7TelemetryService の生成と破棄を担当する画面
/// シングルトンにせず、この画面の寿命に合わせて作る（AGENTS.md「設計の意図」参照）
/// Owns the lifecycle of GT7TelemetryService.
/// Not a singleton — it lives as long as this screen (see "Design Decisions" in AGENTS.md)
class TelemetryAppScreen extends StatefulWidget {
  const TelemetryAppScreen({super.key});

  @override
  State<TelemetryAppScreen> createState() => _TelemetryAppScreenState();
}

class _TelemetryAppScreenState extends State<TelemetryAppScreen> {
  late final GT7TelemetryService service;

  @override
  void initState() {
    super.initState();
    service = GT7TelemetryService();
    // 前回の IP を入力欄に復元する（受信はまだ始めない）/ Restore the last IP into the field (doesn't start receiving)
    service.loadSavedIp();
  }

  @override
  void dispose() {
    service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TelemetryScreen(service: service);
  }
}
