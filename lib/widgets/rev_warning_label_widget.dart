import 'package:material_ui/material_ui.dart';
import '../config/app_strings.dart';

/// 現在の Rev Warning RPM を文字で表示する
/// Shows the current rev warning RPM as text.
class RevWarningLabel extends StatelessWidget {
  final ValueNotifier<int> revWarningRpmNotifier;

  const RevWarningLabel({super.key, required this.revWarningRpmNotifier});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: revWarningRpmNotifier,
      builder: (_, revWarningRpm, __) =>
          Text(AppStrings.revWarningValue(revWarningRpm)),
    );
  }
}
