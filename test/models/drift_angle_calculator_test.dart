import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:gt7_dashboard_flutter/models/drift_angle_calculator.dart';

// Y 軸（上向き）まわりに yawDeg 度回したクォータニオンでドリフト角を計算する
// Calculates the drift angle with a quaternion rotated yawDeg degrees about the Y (up) axis
double? _calc({
  required double yawDeg,
  required double vx,
  required double vz,
}) {
  final half = yawDeg * math.pi / 180 / 2;
  return DriftAngleCalculator.calculate(
    velocityX: vx,
    velocityZ: vz,
    rotationX: 0,
    rotationY: math.sin(half),
    rotationZ: 0,
    rotationW: math.cos(half),
  );
}

// 速度は数値を直接書く。headingSign を掛けて書くと、誰かが符号を戻してもテストが通ってしまうため。
// 実走で確かめた「GT7 の車の前方向は −Z」「右に流すとプラス」をここで固定する
// Velocities are written as literal numbers: scaling by headingSign would let an accidental
// sign flip pass. These pin the on-track findings: "GT7's car forward is −Z" and "a right slide is positive".
void main() {
  test(
    '基準の向きで前（−Z）に進めば 0° / moving forward (−Z) at the reference heading gives 0°',
    () {
      expect(_calc(yawDeg: 0, vx: 0, vz: -10), closeTo(0, 1e-9));
    },
  );

  test('車が回転していても進行方向と同じなら 0° / 0° regardless of heading', () {
    // Y 軸まわりに 90° 回すと、前方向（−Z）は −X を向く / Yawing 90° turns forward (−Z) onto −X
    expect(_calc(yawDeg: 90, vx: -10, vz: 0), closeTo(0, 1e-9));
  });

  test('右に 45° 流れるとプラス 45° / a 45° slide to the right gives +45°', () {
    // 実走で「右に流すとプラス」を確認済み（angleSign = 1）
    // Verified on track that a right slide is positive (angleSign = 1)
    expect(_calc(yawDeg: 0, vx: 10, vz: -10), closeTo(45, 1e-9));
  });

  test('左に 45° 流れるとマイナス 45° / a 45° slide to the left gives −45°', () {
    expect(_calc(yawDeg: 0, vx: -10, vz: -10), closeTo(-45, 1e-9));
  });

  test('バックしていると 180° / reversing gives 180°', () {
    expect(_calc(yawDeg: 0, vx: 0, vz: 10)!.abs(), closeTo(180, 1e-9));
  });

  test('しきい値（2.0 m/s）のすぐ下なら null / null just below the 2.0 m/s threshold', () {
    expect(_calc(yawDeg: 0, vx: 0, vz: -1.9), isNull);
  });

  test('速度が NaN なら null / null when the velocity is NaN', () {
    expect(_calc(yawDeg: 0, vx: double.nan, vz: -10), isNull);
  });

  test('速度が無限大なら null / null when the velocity is infinite', () {
    expect(_calc(yawDeg: 0, vx: double.infinity, vz: -10), isNull);
  });

  test('回転が NaN なら null / null when the rotation is NaN', () {
    expect(
      DriftAngleCalculator.calculate(
        velocityX: 0,
        velocityZ: -10,
        rotationX: 0,
        rotationY: double.nan,
        rotationZ: 0,
        rotationW: 1,
      ),
      isNull,
    );
  });

  test('しきい値ちょうどなら角度が出る / an angle is reported at exactly the threshold', () {
    expect(_calc(yawDeg: 0, vx: 0, vz: -2.0), closeTo(0, 1e-9));
  });
}
