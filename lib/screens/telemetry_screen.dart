import 'package:material_ui/material_ui.dart';
import '../config/app_strings.dart';
import '../services/gt7_telemetry_service.dart';
import '../widgets/drawer_menu_button_widget.dart';
import '../widgets/gauge_card_widget.dart';
import '../widgets/rev_warning_label_widget.dart';
import '../widgets/rpm_display_widget.dart';
import '../widgets/telemetry_drawer_widget.dart';
import '../widgets/warning_indicator_widget.dart';

/// メイン画面。部品（lib/widgets/）を並べるだけで、表示ロジックは各部品が持つ
/// Main screen. Only lays out the parts in lib/widgets/; each part owns its own display logic.
class TelemetryScreen extends StatelessWidget {
  // GT7テレメトリサービスを受け取り、画面全体で共有する
  // Accepts the GT7 telemetry service instance shared across this screen
  final GT7TelemetryService service;

  const TelemetryScreen({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // drawer: 左から開く / endDrawer: 右から開く（現在は左）
      // drawer: slides in from the left / endDrawer: from the right (currently left)
      // Drawer は service を直接受け取り、自分で状態を監視する
      // TelemetryDrawer watches its own state internally
      drawer: TelemetryDrawer(service: service),
      appBar: AppBar(
        title: const Text(AppStrings.appTitle),
        leading: const DrawerMenuButton(),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              // ゲージを追加するときはここに GaugeCard(child: ...) を並べていく
              // To add more gauges, append GaugeCard(child: ...) here
              children: [
                GaugeCard(child: RpmDisplay(rpmNotifier: service.rpmNotifier)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: WarningIndicator(
                    rpmNotifier: service.rpmNotifier,
                    revWarningRpmNotifier: service.revWarningRpmNotifier,
                  ),
                ),
                const SizedBox(height: 12),
                RevWarningLabel(
                  revWarningRpmNotifier: service.revWarningRpmNotifier,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
