import 'package:material_ui/material_ui.dart';

import '../config/app_strings.dart';
import '../theme/app_colors.dart';

/// 車速を数字で小さく表示する / Shows the car speed as a small number.
class SpeedDisplay extends StatelessWidget {
  final ValueNotifier<double> speedNotifier;

  const SpeedDisplay({super.key, required this.speedNotifier});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: speedNotifier,
      builder: (_, kmh, _) => Text(
        AppStrings.speed(kmh),
        style: const TextStyle(
          color: AppColors.meter,
          fontSize: 24,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
