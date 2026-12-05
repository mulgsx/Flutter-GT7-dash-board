import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../theme/app_colors.dart';

/// ドリフト角を横一直線のメーターで表示する。真ん中が 0°（まっすぐ）で、右に流すと右へ、左に流すと左へ針が動く
/// 振れ幅は左右それぞれ [driftGaugeMaxDeg] まで
/// Shows the drift angle as a horizontal center-zero meter: the middle is 0°, the needle moves
/// right for a right slide and left for a left slide, up to [driftGaugeMaxDeg] each way.
class DriftAngleGauge extends StatelessWidget {
  final ValueNotifier<double?> driftAngleNotifier;

  const DriftAngleGauge({super.key, required this.driftAngleNotifier});

  @override
  Widget build(BuildContext context) {
    // repaint に notifier を渡すと、値が変わったときに再描画だけが走る（Widget の再ビルドなし）
    // Passing the notifier as `repaint` repaints on change without rebuilding any widgets
    return CustomPaint(
      painter: _GaugePainter(driftAngleNotifier),
      child: const SizedBox.expand(),
    );
  }
}

// メーターを Canvas に直接描くクラス
//
// 座標の約束（Flutter の Canvas）/ Canvas coordinates in Flutter:
//   - 左上が (0, 0)。x は右へ行くほど大きく、y は「下へ」行くほど大きい
//     Origin (0, 0) is the top-left; x grows to the right and y grows DOWNWARD
//   - なので「上へずらす」は y を引く（centerY - ...）、「下へずらす」は y を足す（centerY + ...）
//     So "move up" means subtracting from y, and "move down" means adding to y
//
// 大きさは全部「unit の何倍か」で決めている。画面サイズが変わっても形が崩れないようにするため
// Every size is a multiple of `unit`, so the shape scales with the screen without distorting
class _GaugePainter extends CustomPainter {
  final ValueNotifier<double?> angleNotifier;

  _GaugePainter(this.angleNotifier) : super(repaint: angleNotifier);

  // 目盛りの間隔（度）。5° ごとに短い目盛り、30° ごとに長い目盛り
  // Tick spacing in degrees: a short tick every 5°, a long tick every 30°
  static const double _minorStepDeg = 5;
  static const double _majorStepDeg = 30;
  // 左右の端に空ける余白（幅に対する割合）。0.04 = 幅の 4% ずつ
  // Side margin as a fraction of the width (0.04 = 4% on each side)
  static const double _sideMargin = 0.04;

  @override
  void paint(Canvas canvas, Size size) {
    // 大きさの基準（unit）。幅の 1/22 と高さの 1/5 の小さいほうを使い、どちらにもはみ出さないようにする
    // 22 や 5 を小さくすると、メーター全体（線の太さ・目盛り・針）が大きくなる
    // Base size unit: the smaller of width/22 and height/5, so nothing overflows either way.
    // Lowering 22 or 5 makes the whole meter (lines, ticks, needle) bigger.
    final unit = math.min(size.width / 22, size.height / 5);
    // メーターの左端・右端の x 座標 / x of the meter's left and right ends
    final left = size.width * _sideMargin;
    final right = size.width * (1 - _sideMargin);
    // メーターの横線を引く高さ（描画エリアの縦の真ん中）/ y of the baseline (vertical middle of the area)
    final centerY = size.height / 2;

    // 角度（度、右がプラス）→ 横位置。-90° が左端、0° が真ん中、+90° が右端になる
    // Angle in degrees (right = positive) → x position: −90° = left end, 0° = middle, +90° = right end
    double xOf(double deg) =>
        left +
        (right - left) * (deg + driftGaugeMaxDeg) / (driftGaugeMaxDeg * 2);

    final angle = angleNotifier.value;
    // 最大目盛りを超えたら端で止める / Clamp at full scale on either side
    final shown = angle == null
        ? 0.0
        : angle.clamp(-driftGaugeMaxDeg, driftGaugeMaxDeg).toDouble();

    // 描く順番＝重なり順。後に描いたものが上に来るので、針は最後に描く
    // Draw order is stacking order: later draws go on top, so the needle comes last
    _drawTrack(canvas, left, right, centerY, unit, xOf(0), xOf(shown));
    _drawTicks(canvas, centerY, unit, xOf);
    _drawNeedle(canvas, xOf(shown), centerY, unit, active: angle != null);
  }

  // 土台の横線と、0° から現在値までの白い帯 / Baseline plus a white band from 0° to the current value
  void _drawTrack(
    Canvas canvas,
    double left,
    double right,
    double centerY,
    double unit,
    double zeroX,
    double valueX,
  ) {
    // 土台の横線：左端から右端まで、暗い白で細く引く。0.06 を大きくすると線が太くなる
    // Baseline: a thin dim line from end to end; raise 0.06 for a thicker line
    canvas.drawLine(
      Offset(left, centerY),
      Offset(right, centerY),
      Paint()
        ..color = AppColors.meterDim
        ..strokeWidth = unit * 0.06,
    );
    // 白い帯：0°（真ん中）から針の位置までを塗る。角度が 0 のときは描かない
    // 右に流れているときは右へ、左のときは左へ伸びる（min / max で左右どちらでも同じ書き方にしている）
    // 0.18 は帯の厚みの半分（上に 0.18、下に 0.18 で合計 0.36）。大きくすると帯が太くなる
    // White band: fills from 0° (middle) to the needle; skipped when the angle is 0.
    // It grows right for a right slide and left for a left slide (min / max handle both).
    // 0.18 is the half-thickness (0.18 above + 0.18 below = 0.36); raise it for a thicker band.
    if (valueX != zeroX) {
      canvas.drawRect(
        Rect.fromLTRB(
          math.min(zeroX, valueX), // 帯の左端 / left edge
          centerY - unit * 0.18, // 帯の上端 / top edge
          math.max(zeroX, valueX), // 帯の右端 / right edge
          centerY + unit * 0.18, // 帯の下端 / bottom edge
        ),
        Paint()..color = AppColors.meter,
      );
    }
  }

  // 5° ごとに短い目盛り、30° ごとに長い目盛り（数字は出さない）
  // Short ticks every 5°, long ticks every 30° (no numbers)
  void _drawTicks(
    Canvas canvas,
    double centerY,
    double unit,
    double Function(double) xOf,
  ) {
    // 短い目盛り：暗い白で細く / Short ticks: thin and dim
    final minorPaint = Paint()
      ..color = AppColors.meterDim
      ..strokeWidth = unit * 0.05;
    // 長い目盛り：白で太く / Long ticks: thicker and white
    final majorPaint = Paint()
      ..color = AppColors.meter
      ..strokeWidth = unit * 0.09;

    // 左端（-90°）から右端（+90°）まで 5° ずつ目盛りを引く
    // Draw a tick every 5° from the left end (−90°) to the right end (+90°)
    for (
      var deg = -driftGaugeMaxDeg;
      deg <= driftGaugeMaxDeg;
      deg += _minorStepDeg
    ) {
      // 30 で割り切れる角度（0, ±30, ±60, ±90）は長い目盛りにする
      // Angles divisible by 30 (0, ±30, ±60, ±90) get a long tick
      final isMajor = deg % _majorStepDeg == 0;
      final x = xOf(deg);
      // 目盛りの長さの半分。横線から上と下に同じだけ伸ばす（長い目盛り 0.6、短い目盛り 0.3）
      // Half the tick length, extended equally above and below the baseline (long 0.6, short 0.3)
      final half = unit * (isMajor ? 0.6 : 0.3);
      canvas.drawLine(
        Offset(x, centerY - half), // 上端 / top end
        Offset(x, centerY + half), // 下端 / bottom end
        isMajor ? majorPaint : minorPaint,
      );
    }
  }

  // 縦線の針。角度が出ていないときは暗くして 0° に置く
  // Vertical needle; dimmed and parked at 0° when no angle is available
  void _drawNeedle(
    Canvas canvas,
    double x,
    double centerY,
    double unit, {
    required bool active,
  }) {
    // 角度が出ているときは白、出ていない（低速・停止中）ときは暗い白
    // White while an angle is available; dim white when it isn't (too slow or stopped)
    final color = active ? AppColors.meter : AppColors.meterDim;

    // ---- 針（縦線）/ Needle (vertical line) ----
    // 針の上端。横線（centerY）から unit の 1.1 倍だけ上（y を引くと上）
    // 1.1 を大きくすると針が上に長くなる
    // Top of the needle: 1.1 units above the baseline (subtracting from y moves up).
    // Raising 1.1 makes the needle taller.
    final top = centerY - unit * 1.1;
    canvas.drawLine(
      Offset(x, top), // 上端 / top end
      // 下端。横線から unit の 0.6 倍だけ下（長い目盛りと同じ長さ）
      // Bottom end: 0.6 units below the baseline (same as a long tick)
      Offset(x, centerY + unit * 0.6),
      Paint()
        ..color = color
        ..strokeWidth =
            unit *
            0.12 // 針の太さ / needle thickness
        ..strokeCap = StrokeCap.round, // 線の端を丸くする / round line ends
    );
  }

  // notifier が同じなら描き直し不要（値の変化は repaint で拾っている）
  // No repaint needed for the same notifier (value changes are picked up via `repaint`)
  @override
  bool shouldRepaint(_GaugePainter oldDelegate) =>
      oldDelegate.angleNotifier != angleNotifier;
}
