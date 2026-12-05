import 'package:material_ui/material_ui.dart';

import '../config/app_strings.dart';
import '../services/gt7_telemetry_service.dart';
import '../widgets/drawer_menu_button_widget.dart';
import '../widgets/drift_angle_display_widget.dart';
import '../widgets/drift_angle_gauge_widget.dart';
import '../widgets/speed_display_widget.dart';
import '../widgets/telemetry_drawer_widget.dart';

/// メイン画面。ドリフト角のメーターを大きく、その下に角度と車速の数字を小さく表示する
/// Main screen: a large drift-angle meter with small angle and speed readouts below it.
class TelemetryScreen extends StatelessWidget {
  // GT7テレメトリサービスを受け取り、画面全体で共有する
  // Accepts the GT7 telemetry service instance shared across this screen
  final GT7TelemetryService service;

  const TelemetryScreen({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 接続設定（IP・開始/停止・ステータス）は左から開く Drawer にまとめる
      // Connection settings (IP, start/stop, status) live in the drawer on the left
      drawer: TelemetryDrawer(service: service),
      appBar: AppBar(
        title: const Text(AppStrings.appTitle),
        leading: const DrawerMenuButton(),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // メーターは残りの高さをすべて使う / The meter takes all remaining height
              Expanded(
                child: DriftAngleGauge(
                  driftAngleNotifier: service.driftAngleNotifier,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  DriftAngleDisplay(
                    driftAngleNotifier: service.driftAngleNotifier,
                  ),
                  const SizedBox(width: 32),
                  SpeedDisplay(speedNotifier: service.speedNotifier),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
