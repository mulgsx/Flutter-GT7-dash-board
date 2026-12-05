import 'package:pointycastle/api.dart';
import 'package:pointycastle/stream/salsa20.dart';
import 'package:flutter/foundation.dart';

import '../config/log_messages.dart';

const int gt7MagicNumber =
    0x47375330; // ASCII "GT70" — 復号成功の証明 / Proves successful decryption
const int _deadbeaf =
    0xDEADBEAF; // IV導出用XOR定数（BEEF ではなく BEAF）/ XOR constant for IV (BEAF not BEEF)

// 復号後のパケット内での各値の位置（バイト）。詳細は docs/packet_structure.md
// Byte offsets of each field in the decrypted packet. See docs/packet_structure.md
const int velocityXOffset = 0x10; // float32, m/s — ワールド速度 X / world velocity X
const int velocityYOffset =
    0x14; // float32, m/s — ワールド速度 Y（上下）/ world velocity Y (vertical)
const int velocityZOffset = 0x18; // float32, m/s — ワールド速度 Z / world velocity Z
// 0x1C〜0x28 は車の回転を表す単位クォータニオン。PD の並びは x, y, z（ベクトル部）, w（スカラー部）
// 0x1C–0x28 is a unit quaternion for the car's rotation, ordered x, y, z (vector) then w (scalar)
const int rotationXOffset = 0x1C; // float32
const int rotationYOffset = 0x20; // float32
const int rotationZOffset = 0x24; // float32
const int rotationWOffset = 0x28; // float32
const int rpmOffset = 0x3C; // float32 — エンジン回転数 / engine RPM
const int speedOffset = 0x4C; // float32, m/s — 車速 / car speed
const int gearOffset =
    0x90; // uint8 — 下位4bit=現在ギア、上位4bit=推奨ギア / lower=current, upper=suggested
const int throttleOffset = 0x91; // uint8, 0〜255 — アクセル / throttle
const int brakeOffset = 0x92; // uint8, 0〜255 — ブレーキ / brake
const int lastLapOffset = 0x7C; // int32, ms — 前周のラップタイム / last lap time
const int revWarningOffset = 0x88; // uint16, rpm — レブ警告開始RPM
const int carIdOffset = 0x124; // int32 — 保存キーとしてのみ使用する車両ID

// Salsa20キー: 固定文字列の先頭32バイト / Salsa20 key: first 32 bytes of the fixed ASCII string
final Uint8List gt7KeyBytes = Uint8List.fromList(
  'Simulator Interface Packet GT7 ver 0.0'.codeUnits,
).sublist(0, 32);

/// GT7 から届いた暗号化パケットを復号する / Decrypts encrypted packets sent by GT7
class GT7Decoder {
  // Salsa20 で復号し、マジックナンバーで成功を確認する
  // 失敗時は例外を投げず空の Uint8List を返す。呼び出し側は必ず isEmpty を確認すること
  // Decrypts with Salsa20 and verifies success via the magic number.
  // Never throws: returns an empty Uint8List on failure — callers must check isEmpty.
  static Uint8List decodeSalsa20(Uint8List encryptedData) {
    // IV が 64〜68 バイト目にあるため、それより短いものは復号できない
    // The IV lives at bytes 64–68, so anything shorter can't be decrypted
    if (encryptedData.length < 68) {
      debugPrint(LogMessages.packetTooShort(encryptedData.length));
      return Uint8List(0);
    }

    try {
      // IV導出: encrypted[64:68] → iv1、iv2 = iv1 XOR DEADBEAF
      // iv = iv2_LE(4byte) + iv1_LE(4byte) ← 順序が逆になることに注意
      // IV derivation: iv2 = iv1 XOR DEADBEAF; iv = iv2_LE + iv1_LE (order matters)
      final ivBytesSource = encryptedData.sublist(64, 68);
      final data = ByteData.sublistView(ivBytesSource);

      final iv1 = data.getUint32(0, Endian.little);
      final iv2 = iv1 ^ _deadbeaf;

      final iv = Uint8List(8);
      final ivBuffer = ByteData.view(iv.buffer);
      ivBuffer.setUint32(0, iv2, Endian.little);
      ivBuffer.setUint32(4, iv1, Endian.little);

      // 固定キー + パケットごとの IV で復号する / Decrypt with the fixed key and the per-packet IV
      final cipher = Salsa20Engine();
      final keyParam = KeyParameter(gt7KeyBytes);
      final params = ParametersWithIV(keyParam, iv);

      final decrypted = Uint8List(encryptedData.length);
      cipher.init(false, params);
      cipher.processBytes(encryptedData, 0, encryptedData.length, decrypted, 0);

      // 先頭 4 バイトが "GT70" なら復号成功。違えばキーか IV が誤っている
      // The first 4 bytes read "GT70" on success; otherwise the key or IV is wrong
      final magic = ByteData.view(decrypted.buffer).getUint32(0, Endian.little);
      if (magic != gt7MagicNumber) {
        debugPrint(LogMessages.magicMismatch(magic, gt7MagicNumber));
        return Uint8List(0);
      }

      return decrypted;
    } catch (e) {
      debugPrint(LogMessages.decryptFailed(e));
      return Uint8List(0);
    }
  }

  // 指定位置の float32 を読む。データが足りなければ 0.0（現在は未使用）
  // Reads a float32 at the offset; returns 0.0 if the data is too short (currently unused)
  static double getFloat(Uint8List decoded, int offset) {
    return (decoded.length >= offset + 4)
        ? ByteData.sublistView(decoded).getFloat32(offset, Endian.little)
        : 0.0;
  }
}

/// 復号済みパケット 1 件分の値 / Values decoded from one decrypted packet
///
/// 新しい値を使うときは、オフセット定数を足してここにフィールドを追加する
/// To use a new field, add an offset constant above and a field here
class GT7Packet {
  final double speedKmh; // 車速 km/h / speed in km/h
  final double engineRPM; // エンジン回転数 / engine RPM
  final int gear; // 現在ギア（0=ニュートラル/リバース）/ current gear (0 = neutral/reverse)
  final double gas; // アクセル 0.0〜1.0 / throttle 0.0–1.0
  final double brake; // ブレーキ 0.0〜1.0 / brake 0.0–1.0
  final int
  lapTime; // 前周のラップタイム ms、-1 = 未取得 / last lap in ms, -1 if unavailable
  final double velocityX; // ワールド速度 X m/s / world velocity X in m/s
  final double
  velocityY; // ワールド速度 Y m/s（ログ確認用）/ world velocity Y in m/s (for log checks)
  final double velocityZ; // ワールド速度 Z m/s / world velocity Z in m/s
  final double rotationX; // 回転クォータニオン x / rotation quaternion x
  final double rotationY; // 回転クォータニオン y / rotation quaternion y
  final double rotationZ; // 回転クォータニオン z / rotation quaternion z
  final double rotationW; // 回転クォータニオン w / rotation quaternion w
  final int revWarningRpm; // -1 = パケット不足で未取得 / -1 when the packet was too short
  final int
  carId; // -1 = 同上（未確定の車） / -1 when unknown (no reliable car identity yet)

  const GT7Packet({
    required this.speedKmh,
    required this.engineRPM,
    required this.gear,
    required this.gas,
    required this.brake,
    required this.lapTime,
    required this.velocityX,
    required this.velocityY,
    required this.velocityZ,
    required this.rotationX,
    required this.rotationY,
    required this.rotationZ,
    required this.rotationW,
    required this.revWarningRpm,
    required this.carId,
  });

  // 復号済みバイト列から各値を読み取る。パケットが短くて読めない値は 0 か -1 になる
  // Reads each field from the decrypted bytes; fields beyond the packet length become 0 or -1
  factory GT7Packet.fromBytes(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    final speedMs = data.getFloat32(speedOffset, Endian.little);
    final gearByte = bytes.length > gearOffset ? bytes[gearOffset] : 0;
    final throttleByte = bytes.length > throttleOffset
        ? bytes[throttleOffset]
        : 0;
    final brakeByte = bytes.length > brakeOffset ? bytes[brakeOffset] : 0;
    final lapTimeMs = bytes.length >= lastLapOffset + 4
        ? data.getInt32(lastLapOffset, Endian.little)
        : -1;
    // GT7 は 500rpm 刻みでしか報告しない。手動入力で上書きできるようにするための土台
    // GT7 only reports this in 500rpm steps; decoded here so the UI can let the user override it
    final revWarningRpm = bytes.length >= revWarningOffset + 2
        ? data.getUint16(revWarningOffset, Endian.little)
        : -1;
    final carId = bytes.length >= carIdOffset + 4
        ? data.getInt32(carIdOffset, Endian.little)
        : -1;

    return GT7Packet(
      speedKmh: speedMs * 3.6,
      engineRPM: data.getFloat32(rpmOffset, Endian.little),
      gear:
          gearByte &
          0x0F, // 下位4ビット=現在ギア、上位4ビット=推奨ギア(15=提示なし) / lower=current, upper=suggested(15=none)
      gas:
          throttleByte /
          255.0, // 0〜255 → 0.0〜1.0 に正規化 / Normalize 0-255 to 0.0-1.0
      brake: brakeByte / 255.0,
      lapTime: lapTimeMs,
      // 速度と回転は 0x2C より手前にあり、復号できた時点で必ず読める（復号には 68 バイト以上が必要）
      // Velocity and rotation sit below 0x2C, so they're always present once decryption succeeds (needs ≥ 68 bytes)
      velocityX: data.getFloat32(velocityXOffset, Endian.little),
      velocityY: data.getFloat32(velocityYOffset, Endian.little),
      velocityZ: data.getFloat32(velocityZOffset, Endian.little),
      rotationX: data.getFloat32(rotationXOffset, Endian.little),
      rotationY: data.getFloat32(rotationYOffset, Endian.little),
      rotationZ: data.getFloat32(rotationZOffset, Endian.little),
      rotationW: data.getFloat32(rotationWOffset, Endian.little),
      revWarningRpm: revWarningRpm,
      carId: carId,
    );
  }
}
