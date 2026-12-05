import 'dart:math' as math;

import '../config/app_config.dart';

/// 車の向きと進行方向から、ドリフト角を求める純粋関数
/// パケットの解析とは分けてあるので、単体でテストできる
/// Pure function that derives the drift angle from the car's heading and its travel direction.
/// Kept separate from packet parsing so it can be unit-tested on its own.
///
/// ドリフト角 = 「車の前方向」と「実際に進んでいる方向」の水平面（XZ）でのズレ
/// Drift angle = the horizontal (XZ-plane) difference between where the car points and where it moves.
class DriftAngleCalculator {
  DriftAngleCalculator._();

  /// ドリフト角を度で返す。低速で向きが定まらないときは null
  /// Returns the drift angle in degrees, or null when too slow for a stable direction.
  ///
  /// - velocityX / velocityZ: ワールド座標の速度 m/s（パケット 0x10 / 0x18）
  ///   World-space velocity in m/s (packet 0x10 / 0x18)
  /// - rotationX〜W: 車の回転を表す単位クォータニオン（0x1C〜0x28、x, y, z, w の順）
  ///   Unit quaternion of the car's rotation (0x1C–0x28, ordered x, y, z, w)
  ///
  /// 符号と前方向の軸は公開情報では確定していないため、実走で確かめて [headingSign] / [angleSign] を決めた
  /// （直線で 0°、右に流すとプラス）。根拠は docs/drift_angle_calculation.md
  /// The sign convention and forward axis aren't publicly documented, so [headingSign] / [angleSign]
  /// were set from real runs (0° straight, positive for a right slide). See docs/drift_angle_calculation.md
  static double? calculate({
    required double velocityX,
    required double velocityZ,
    required double rotationX,
    required double rotationY,
    required double rotationZ,
    required double rotationW,
    double minSpeedMs = driftMinSpeedMs,
  }) {
    // 低速だと速度ベクトルの向きがノイズで暴れるので表示しない
    // At low speed the velocity direction is dominated by noise, so don't report an angle
    final speed = math.sqrt(velocityX * velocityX + velocityZ * velocityZ);
    // NaN や無限大（壊れたパケットなど）も弾く。NaN は比較が常に false になり、
    // speed < minSpeedMs だけではすり抜けてしまうため
    // Also bail out on NaN / infinity (e.g. a corrupted packet): comparisons with NaN
    // are always false, so `speed < minSpeedMs` alone would let it through
    if (!speed.isFinite || speed < minSpeedMs) return null;

    // 車の前方向ベクトル = クォータニオンで (0, 0, 1) を回転したもの（XZ 成分だけ使う）
    // Car's forward vector = (0, 0, 1) rotated by the quaternion (only the XZ part is needed)
    final forwardX =
        headingSign * 2 * (rotationX * rotationZ + rotationW * rotationY);
    final forwardZ =
        headingSign * (1 - 2 * (rotationX * rotationX + rotationY * rotationY));

    // 内積 = 同じ向きの成分、外積 = 横向きの成分。atan2 で -180°〜180° の角度になる
    // Dot = aligned component, cross = sideways component; atan2 gives an angle in −180°..180°
    final dot = forwardX * velocityX + forwardZ * velocityZ;
    final cross = forwardX * velocityZ - forwardZ * velocityX;
    final radians = math.atan2(cross, dot);
    // 回転のほうに NaN が来ると、ここで結果が NaN になる。メーターに渡さないよう null にする
    // A NaN in the rotation surfaces here as a NaN result; return null so it never reaches the meter
    if (!radians.isFinite) return null;

    return angleSign * radians * 180 / math.pi;
  }

  /// 前方向の軸。+Z が前なら 1、−Z が前なら -1
  /// 実走で +Z（1）にすると直線で 180° 付近が出たため、GT7 の車の前方向は −Z と判断して -1 にした
  /// Forward axis: 1 if +Z is forward, -1 if −Z is.
  /// With +Z (1), a real run showed ~180° on straights, so GT7's car forward is −Z → set to -1
  static const double headingSign = -1;

  /// 左右の向き。1 = 右に流すとプラス（実走で確認済み）。逆になったら -1 にする
  /// Left/right convention: 1 = a right slide is positive (verified on track); use -1 if it ever flips
  static const double angleSign = 1;
}
