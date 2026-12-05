import 'package:material_ui/material_ui.dart';

import '../../config/app_strings.dart';
import '../../services/gt7_telemetry_service.dart';
import '../../theme/app_colors.dart';

/// 受信の開始／停止を切り替えるボタン / Button that toggles receiving on and off
class ListenToggleButton extends StatelessWidget {
  final GT7TelemetryService service;

  const ListenToggleButton({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      // 受信中かどうかを監視する / Watches whether the service is listening
      valueListenable: service.isListeningNotifier,
      builder: (context, isListening, _) {
        return ElevatedButton(
          style: ElevatedButton.styleFrom(
            // 受信中: statusError（stop） / 停止中: statusReceiving（start）
            // Listening: statusError (stop) / Stopped: statusReceiving (start)
            backgroundColor: isListening
                ? AppColors.statusError
                : AppColors.statusReceiving,
            // 赤・緑どちらでも視認できるよう文字色は白固定
            // White text ensures readability on both colors
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          // 開始ボタン押下時にIPアドレスを渡してリスニングを開始し、成功時のみDrawerを閉じる
          // Starts listening with the entered IP address; closes the drawer only on success
          // 停止ボタン押下時にリスニングを停止する（Drawerは閉じない）
          // Stops listening when the stop button is tapped (does not close the drawer)
          onPressed: isListening
              ? service.stopListening
              : () async {
                  final success = await service.startListening(
                    service.ipController.text,
                  );
                  if (success && context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
          child: Text(
            isListening ? AppStrings.stopReceiving : AppStrings.startReceiving,
          ),
        );
      },
    );
  }
}
