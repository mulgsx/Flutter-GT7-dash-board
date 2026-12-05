import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'dialogs/input_value_dialog.dart';

/// タップすると InputValueDialog で値を入力させる入力欄
/// その場ではキーボードを出さず、ダイアログ側で入力・確定する
/// A text field that opens InputValueDialog when tapped.
/// It never shows the keyboard itself; input and confirmation happen in the dialog.
class DialogInputField extends StatelessWidget {
  // 表示と入力の両方で共有するコントローラ / Controller shared by the field and the dialog
  final TextEditingController controller;
  // 欄のラベルとダイアログのタイトルに使う / Used for both the field label and the dialog title
  final String label;
  // ダイアログ内のヒント / Hint inside the dialog
  final String hintText;
  // 欄に出すヒント。省略時は hintText と同じ / Hint shown on the field; defaults to hintText
  final String? fieldHintText;
  final bool enabled;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;

  const DialogInputField({
    super.key,
    required this.controller,
    required this.label,
    required this.hintText,
    this.fieldHintText,
    this.enabled = true,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.focusNode,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      // タップ時はダイアログで入力させ、この場ではキーボードを出さない
      // Tapping opens the input dialog instead of showing the keyboard here
      readOnly: true,
      showCursor: false,
      onTap: () => InputValueDialog.show(
        context,
        title: label,
        controller: controller,
        focusNode: focusNode,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        hintText: hintText,
        onSubmitted: onSubmitted,
      ),
      decoration: InputDecoration(
        // フォーカス時に上に浮き上がるラベル / Label that floats above the field when focused
        labelText: label,
        // 未入力時にグレーで表示されるヒント / Placeholder shown in grey when empty
        hintText: fieldHintText ?? hintText,
        // 枠線を四角形で表示する / Displays a rectangular border around the field
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
