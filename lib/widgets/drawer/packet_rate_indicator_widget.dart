import 'package:material_ui/material_ui.dart';

import '../../config/app_strings.dart';
import '../../services/gt7_telemetry_service.dart';

/// パケット受信のたびに光るパルスドット + 受信レート（Hz）表示
/// Pulse dot that lights up on each packet, plus the reception rate in Hz
class PacketRateIndicator extends StatefulWidget {
  final GT7TelemetryService service;

  const PacketRateIndicator({super.key, required this.service});

  @override
  State<PacketRateIndicator> createState() => _PacketRateIndicatorState();
}

class _PacketRateIndicatorState extends State<PacketRateIndicator>
    with SingleTickerProviderStateMixin {
  // パルスアニメーション用コントローラ / Controller for the pulse animation
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    // 1.0（明るい）→ 0.0（暗い）へフェードアウトする / Fades from bright to dim
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeOut));
    // パケットが届くたびにアニメーションをリセットして再生する
    // Restart animation each time a new packet arrives
    widget.service.packetCountNotifier.addListener(_onPacket);
  }

  // packetCountNotifier の更新（200ms ごと）に合わせてドットを光らせ直す
  // Re-flash the dot whenever packetCountNotifier updates (every 200 ms)
  void _onPacket() {
    _pulseController.forward(from: 0.0);
  }

  @override
  void dispose() {
    widget.service.packetCountNotifier.removeListener(_onPacket);
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // パケット受信のたびに光るパルスドット / Pulse dot that lights up on each packet
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, _) {
            return Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color.lerp(
                  Colors.green.shade900,
                  Colors.greenAccent,
                  _pulseAnimation.value,
                ),
              ),
            );
          },
        ),
        const SizedBox(width: 8),
        ValueListenableBuilder<double>(
          // 受信レート（Hz）を監視する / Watches the reception rate in Hz
          valueListenable: widget.service.packetRateNotifier,
          builder: (context, rate, _) =>
              Text(AppStrings.hz(rate), style: const TextStyle(fontSize: 16)),
        ),
      ],
    );
  }
}
