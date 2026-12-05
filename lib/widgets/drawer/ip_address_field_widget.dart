import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../config/app_strings.dart';
import '../../services/gt7_telemetry_service.dart';
import '../dialog_input_field_widget.dart';

/// PS5 の IP アドレス入力欄 / PS5 IP address input field
class IpAddressField extends StatelessWidget {
  final GT7TelemetryService service;

  const IpAddressField({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return DialogInputField(
      // 入力値は service 側で管理し、startListening() で参照する
      // The value is managed by the service and read when startListening() is called
      controller: service.ipController,
      label: AppStrings.ipLabel,
      hintText: AppStrings.ipHint,
      // 数字キーボードを表示する
      // decimal: true  → .（ドット）キーを表示する（IPアドレスに必要）
      // signed: false  → −（マイナス）キーを非表示にする（IPに不要）
      // Shows a numeric keyboard
      // decimal: true  → show the . key (needed for IP addresses)
      // signed: false  → hide the − key (not needed for IP)
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: false,
      ),
      // キーボードをすり抜けた入力を制限する
      // 数字（0〜9）とドット（.）以外は入力できない
      // Filters out any input that passes through the keyboard
      // Only digits (0–9) and dots (.) are allowed
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9\.]'))],
    );
  }
}
