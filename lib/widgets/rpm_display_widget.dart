import 'package:material_ui/material_ui.dart';
import '../config/app_strings.dart';

/// エンジン回転数を大きな文字で表示する / Shows engine RPM in large text
class RpmDisplay extends StatelessWidget {
  final ValueNotifier<double> rpmNotifier;

  const RpmDisplay({super.key, required this.rpmNotifier});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: rpmNotifier,
      builder: (_, rpm, __) => Text(
        AppStrings.rpm(rpm),
        style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
      ),
    );
  }
}
