import 'package:material_ui/material_ui.dart';
import '../extensions/build_context_extensions.dart';
import '../services/gt7_telemetry_service.dart';
import 'drawer/connection_status_text_widget.dart';
import 'drawer/drawer_title_widget.dart';
import 'drawer/ip_address_field_widget.dart';
import 'drawer/listen_toggle_button_widget.dart';
import 'drawer/packet_rate_indicator_widget.dart';
import 'drawer/rev_warning_field_widget.dart';

/// 接続設定用の Drawer。部品（drawer/）を並べるだけで、各部品が自分で service を監視する
/// Connection settings drawer. Only lays out the parts in drawer/; each part watches the service itself.
class TelemetryDrawer extends StatelessWidget {
  final GT7TelemetryService service;

  const TelemetryDrawer({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Drawer(
        // 横向き画面の40%を占める幅に設定する / Set width to 40% of the landscape screen
        width: MediaQuery.of(context).size.width * 0.4,
        child: SingleChildScrollView(
          // キーボード表示時に入力欄が隠れないよう下に余白を追加する
          // Add bottom padding so input fields stay visible above the keyboard
          padding: context.keyboardPadding,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                // Drawer 内の全 Widget を幅いっぱいに伸ばす / Stretches all children to full drawer width
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const DrawerTitle(),
                  IpAddressField(service: service),
                  const SizedBox(height: 12),
                  RevWarningField(service: service),
                  const SizedBox(height: 12),
                  ListenToggleButton(service: service),
                  const SizedBox(height: 12),
                  PacketRateIndicator(service: service),
                  const Divider(),
                  ConnectionStatusText(service: service),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
