import 'package:material_ui/material_ui.dart';

import '../../config/app_strings.dart';
import '../../services/gt7_telemetry_service.dart';
import '../../theme/app_colors.dart';

/// 接続ステータスを種別ごとの色で表示する / Shows the connection status, colored by its type
class ConnectionStatusText extends StatelessWidget {
  final GT7TelemetryService service;

  const ConnectionStatusText({super.key, required this.service});

  // ステータス種別 → 表示色 / Maps a status type to its display color
  static Color _colorFor(StatusType statusType) {
    switch (statusType) {
      case StatusType.receiving:
        return AppColors.statusReceiving;
      case StatusType.error:
        return AppColors.statusError;
      case StatusType.connecting:
        return AppColors.statusConnecting;
      case StatusType.idle:
        return AppColors.statusIdle;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      // 接続ステータスのテキストを監視する / Watches the connection status text
      valueListenable: service.statusNotifier,
      builder: (context, status, _) {
        return ValueListenableBuilder<StatusType>(
          // 接続ステータスの種別を監視する / Watches the connection status type
          valueListenable: service.statusTypeNotifier,
          builder: (context, statusType, _) {
            return Text(
              AppStrings.status(status),
              style: TextStyle(fontSize: 14, color: _colorFor(statusType)),
            );
          },
        );
      },
    );
  }
}
