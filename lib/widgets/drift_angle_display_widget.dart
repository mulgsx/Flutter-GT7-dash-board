import 'package:material_ui/material_ui.dart';

import '../config/app_strings.dart';
import '../theme/app_colors.dart';

/// ドリフト角を「R 23.4°」のように左右付きの数字で小さく表示する（メーターの補助）。角度が出ないとき（低速・停止中）は "--"
/// Shows the drift angle as a small number alongside the meter; "--" when unavailable (too slow or stopped).
class DriftAngleDisplay extends StatelessWidget {
  final ValueNotifier<double?> driftAngleNotifier;

  const DriftAngleDisplay({super.key, required this.driftAngleNotifier});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double?>(
      valueListenable: driftAngleNotifier,
      builder: (_, angle, _) => Text(
        angle == null
            ? AppStrings.driftNoValue
            // 「R 23.4°」「L 23.4°」の形で、左右と大きさを見せる
            // Shown as "R 23.4°" / "L 23.4°": side plus magnitude
            : AppStrings.driftAngle(angle),
        style: const TextStyle(
          color: AppColors.meter,
          fontSize: 24,
          // 桁数が変わっても数字の幅が揃い、表示が左右に揺れないようにする
          // Tabular figures keep digit widths equal so the number doesn't jitter sideways
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
