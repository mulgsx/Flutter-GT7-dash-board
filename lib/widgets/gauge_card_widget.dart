import 'package:material_ui/material_ui.dart';

/// ゲージを共通のカードレイアウトで包む / Wraps a gauge in the shared card layout.
///
/// 見た目（影・余白）を変えるときはここだけ直せば全ゲージに反映される。
/// Change elevation/padding here to restyle every gauge at once.
class GaugeCard extends StatelessWidget {
  final Widget child;

  const GaugeCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(padding: const EdgeInsets.all(16.0), child: child),
    );
  }
}
