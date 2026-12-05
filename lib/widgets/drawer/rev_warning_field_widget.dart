import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../config/app_strings.dart';
import '../../services/gt7_telemetry_service.dart';
import '../dialog_input_field_widget.dart';

/// 車ごとの Rev Warning RPM 入力欄 / Per-car rev warning RPM input field
class RevWarningField extends StatelessWidget {
  final GT7TelemetryService service;

  const RevWarningField({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      // GT7未接続の間（car_id 未確定）は入力欄を非活性にする
      // Disabled while not connected to GT7 (car_id not yet known)
      valueListenable: service.revWarningEditableNotifier,
      builder: (context, editable, _) {
        return DialogInputField(
          // 値は service 側で管理する（IP フィールドと同じパターン）
          // Value is managed by the service, same pattern as the IP field
          controller: service.revWarningController,
          enabled: editable,
          label: AppStrings.revWarningLabel,
          hintText: AppStrings.revWarningHint,
          fieldHintText: editable
              ? AppStrings.revWarningHint
              : AppStrings.revWarningDisabledHint,
          focusNode: service.revWarningFocusNode,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          // Enter で確定した場合もフォーカスを外さず保存できるようにする
          // Also commit on Enter, so it saves without requiring the user to tap away
          onSubmitted: service.commitRevWarningOverride,
        );
      },
    );
  }
}
