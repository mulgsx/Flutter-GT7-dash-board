import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:udp/udp.dart';

import '../config/app_config.dart';
import '../models/drift_angle_calculator.dart';
import '../models/gt7_models.dart';
import '../config/app_strings.dart';
import '../config/log_messages.dart';

/// 接続ステータスの種別。表示色や分岐の判定に使う
/// Connection status category; used for colors and branching
enum StatusType {
  idle, // 停止中 / stopped
  connecting, // ポート確保中・パケット待ち / binding or waiting for packets
  receiving, // 受信中 / receiving packets
  error, // エラーで停止 / stopped due to an error
}

// GT7 との UDP 通信を担当するクラス
// 受信 → 復号 → デコードした値を各 Notifier に流し、Widget はそれを監視して表示する
// TelemetryAppScreen の initState で生成し、dispose で破棄する
// Handles UDP communication with GT7.
// Receives → decrypts → decodes packets and pushes values into Notifiers that widgets listen to.
// Created in TelemetryAppScreen.initState and disposed in its dispose.
class GT7TelemetryService {
  // ===== UI に公開する値 / Values exposed to the UI =====

  // ドリフト角（度）。パケットごと（約 60Hz）に更新。低速で計算できないときは null
  // Drift angle in degrees, updated every packet (~60 Hz); null when too slow to calculate
  final ValueNotifier<double?> driftAngleNotifier = ValueNotifier(null);
  // 車速 km/h。ドリフト角が出ない理由（低速）を見せるために表示する
  // Speed in km/h; shown so it's clear why no drift angle appears at low speed
  final ValueNotifier<double> speedNotifier = ValueNotifier(0.0);
  // 開始してからの受信パケット総数（200ms ごとに反映）/ Total packets since start (published every 200 ms)
  final ValueNotifier<int> packetCountNotifier = ValueNotifier(0);
  // 直近1秒間に受信したパケット数 = 受信レート（Hz）/ Packets received in the last 1 second = reception rate in Hz
  final ValueNotifier<double> packetRateNotifier = ValueNotifier(0.0);
  // Drawer に表示するステータス文言（表示専用。判定には使わない）
  // Status text shown in the drawer (display only — never use it for logic)
  final ValueNotifier<String> statusNotifier = ValueNotifier(
    AppStrings.statusIdle,
  );
  // ステータスの種別。色分けや分岐の判定はこちらを使う
  // Status category; use this for colors and branching
  final ValueNotifier<StatusType> statusTypeNotifier = ValueNotifier(
    StatusType.idle,
  );
  // 接続先（または最後に受信した）PS5 の IP / IP of the target (or last received-from) PS5
  final ValueNotifier<String> currentIpNotifier = ValueNotifier(defaultIp);
  // 受信中なら true。開始/停止ボタンの切り替えに使う / true while listening; drives the Start/Stop button
  final ValueNotifier<bool> isListeningNotifier = ValueNotifier(false);
  // Drawer の IP 入力欄。画面を閉じても値が残るよう service 側で持つ
  // IP field in the drawer; owned here so the value survives the drawer closing
  final TextEditingController ipController = TextEditingController(
    text: defaultIp,
  );

  // ===== 内部状態 / Internal state =====

  // ポート 33740 で受信する UDP ソケット。停止中は null / UDP socket bound to port 33740; null while stopped
  UDP? _receiver;
  // 受信ストリームの購読。cancel すると _handlePacket が呼ばれなくなる
  // Subscription to the receive stream; cancelling stops _handlePacket calls
  StreamSubscription? _udpSubscription;
  // 100ms ごとに _sendHeartbeat を呼ぶ。消さないこと（AGENTS.md 参照）
  // Calls _sendHeartbeat every 100 ms. Do not remove (see AGENTS.md)
  Timer? _heartbeatTimer;
  // 200ms ごとにパケット数と Hz を UI に反映する / Publishes packet count and Hz to the UI every 200 ms
  Timer? _displayUpdateTimer;
  // 60Hz でインクリメント。UIへの反映は _displayUpdateTimer で200ms に間引く
  // Incremented at 60 Hz; throttled to UI via _displayUpdateTimer at 200 ms
  int _rawPacketCount = 0;
  // Hz 計算用：直近パケットの受信時刻（マイクロ秒）をリングバッファ的に保持する
  // Holds recent packet timestamps (microseconds) for rolling 1-second Hz calculation
  final List<int> _packetTimestamps = [];
  // 受信対象の PS5 の IP。これ以外から届いたパケットは捨てる
  // IP of the PS5 to receive from; packets from any other address are dropped
  String _targetIp = defaultIp;

  // アプリ起動時に SharedPreferences から前回保存した IP を復元する
  // 保存がない場合（初回起動など）は defaultIp を使う
  // Restores the previously saved IP from SharedPreferences on app launch;
  // falls back to defaultIp if nothing has been saved yet
  Future<void> loadSavedIp() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(prefIpKey) ?? defaultIp;
      currentIpNotifier.value = saved;
      ipController.text = saved;
      _targetIp = saved;
      debugPrint(LogMessages.ipLoaded(saved));
    } catch (e) {
      debugPrint(LogMessages.ipLoadFailed(e));
    }
  }

  /// IP アドレスを SharedPreferences に保存する / Saves the IP address to SharedPreferences
  Future<void> _saveIp(String ip) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefIpKey, ip);
      debugPrint(LogMessages.ipSaved(ip));
    } catch (e) {
      debugPrint(LogMessages.ipSaveFailed(e));
    }
  }

  /// IP アドレスの形式を検証する / Validates the IP address format
  bool isValidIp(String ip) => InternetAddress.tryParse(ip) != null;

  // 指定した IP の PS5 からテレメトリ受信を開始する
  // 流れ: IP 検証 → 保存 → (受信中なら一旦停止) → ポートをバインド → タイマー開始 → 受信開始
  // 成功したら true。IP が不正、またはポートを確保できなければ false（理由は statusNotifier に出る）
  // Starts receiving telemetry from the PS5 at the given IP.
  // Flow: validate IP → save → (stop if already running) → bind port → start timers → start receiving
  // Returns true on success; false on invalid IP or bind failure (reason is shown via statusNotifier)
  Future<bool> startListening(String targetIp) async {
    // 前後の空白を削除する / Remove leading and trailing whitespace
    final ip = targetIp.trim();
    debugPrint(LogMessages.targetIpSet(ip));

    // IP アドレスの形式を検証する / Validate the IP address format
    if (!isValidIp(ip)) {
      statusNotifier.value = AppStrings.statusInvalidIp;
      statusTypeNotifier.value = StatusType.error;
      return false;
    }

    // IP アドレスを保存する / Save the IP address
    await _saveIp(ip);
    _targetIp = ip;
    currentIpNotifier.value = ip;

    // 既にリスニングしている場合は停止する / Stop if already listening
    if (isListeningNotifier.value || _receiver != null) {
      stopListening();
      // ソケットが完全に閉じるまで待つ / Wait for the socket to fully close
      await Future.delayed(const Duration(milliseconds: 100));
    }

    statusNotifier.value = AppStrings.statusBinding(receivePort);
    statusTypeNotifier.value = StatusType.connecting;

    try {
      // UDP レシーバーを指定されたポートにバインドする / Bind UDP receiver to the specified port
      _receiver = await UDP.bind(Endpoint.any(port: Port(receivePort)));
      debugPrint(LogMessages.udpBound(receivePort));
    } catch (e) {
      debugPrint(LogMessages.udpBindFailed(e));
      statusNotifier.value = AppStrings.statusBindFailed(receivePort, e);
      statusTypeNotifier.value = StatusType.error;
      _receiver = null;
      return false;
    }
    // リスニング状態を更新する / Update listening state
    isListeningNotifier.value = true;
    statusNotifier.value = AppStrings.statusListening(_targetIp);
    statusTypeNotifier.value = StatusType.connecting;

    // 前回の受信数をリセットする / Reset the count from the previous session
    _rawPacketCount = 0;
    packetCountNotifier.value = 0;

    // 60fps の UI 再ビルドを抑制するため200ms で間引く / Throttle to suppress 60 fps UI rebuilds
    _displayUpdateTimer?.cancel();
    _displayUpdateTimer = Timer.periodic(const Duration(milliseconds: 200), (
      _,
    ) {
      if (packetCountNotifier.value != _rawPacketCount) {
        packetCountNotifier.value = _rawPacketCount;
      }
      // 1秒より古いタイムスタンプを除去し、残った数を Hz として通知する
      // Remove timestamps older than 1 second and report the remaining count as Hz
      final cutoff = DateTime.now().microsecondsSinceEpoch - 1000000;
      _packetTimestamps.removeWhere((t) => t < cutoff);
      packetRateNotifier.value = _packetTimestamps.length.toDouble();
    });

    // PS5 はこれが途絶えると約5秒でテレメトリ送信を停止する / PS5 stops sending within ~5s without this
    _heartbeatTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      _sendHeartbeat();
    });

    // 受信したパケットを 1 件ずつ _handlePacket に渡す
    // Feeds each received datagram to _handlePacket
    _udpSubscription = _receiver!.asStream().listen(
      _handlePacket,
      // ソケットエラー時: ERROR を表示して停止する（stopListening は ERROR を上書きしない）
      // On socket error: show ERROR and stop (stopListening keeps the ERROR status)
      onError: (error) {
        debugPrint(LogMessages.streamFailed(error));
        statusNotifier.value = AppStrings.statusStreamFailed(error);
        statusTypeNotifier.value = StatusType.error;
        stopListening();
      },
      // ソケットが閉じられたとき: 後片付けのため停止する
      // When the socket is closed: stop to clean up
      onDone: () {
        debugPrint(LogMessages.streamClosed);
        statusNotifier.value = AppStrings.statusClosed;
        statusTypeNotifier.value = StatusType.idle;
        stopListening();
      },
    );

    return true;
  }

  // 受信を止めて、startListening で作ったものをすべて片付ける
  // 何度呼んでも安全（未開始でも可）。startListening の再接続前や onError/onDone からも呼ばれる
  // Stops receiving and tears down everything startListening created.
  // Safe to call repeatedly (even if never started); also called before reconnecting and from onError/onDone.
  void stopListening() {
    // ハートビートを止める → PS5 は数秒でテレメトリ送信をやめる
    // Stop the heartbeat; the PS5 stops streaming within a few seconds
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;

    // 表示更新（パケット数・Hz）の間引きタイマーを止める / Stop the display throttle timer (count, Hz)
    _displayUpdateTimer?.cancel();
    _displayUpdateTimer = null;

    // 受信ストリームの購読を解除する / Unsubscribe from the receive stream
    _udpSubscription?.cancel();
    _udpSubscription = null;

    // ポート 33740 を解放する（再バインドできるように）/ Release port 33740 so it can be bound again
    _receiver?.close();
    _receiver = null;

    // 開始/停止ボタンの表示を「開始」に戻す / Switch the Start/Stop button back to "Start"
    isListeningNotifier.value = false;
    // 停止時にタイムスタンプとレートをリセットする / Reset timestamps and rate on stop
    _packetTimestamps.clear();
    packetRateNotifier.value = 0.0;
    // 停止中は角度を出さない / Don't show an angle while stopped
    driftAngleNotifier.value = null;

    // ERROR ステータスは停止時に上書きしない / Preserve ERROR status on stop
    if (statusTypeNotifier.value != StatusType.error) {
      statusNotifier.value = AppStrings.statusStopped;
      statusTypeNotifier.value = StatusType.idle;
    }

    debugPrint(LogMessages.listeningStopped);
  }

  // パケットを 1 件受け取るたびに呼ばれる（約 60Hz）
  // 流れ: 送信元チェック → 復号 → 統計更新 → ステータス更新 → デコード → 各 Notifier へ反映
  // Called for every received datagram (~60 Hz).
  // Flow: check sender → decrypt → update stats → update status → decode → push to Notifiers
  void _handlePacket(Datagram? datagram) {
    // ソケットが閉じる途中などで null が来ることがある / May be null, e.g. while the socket is closing
    if (datagram == null) {
      debugPrint(LogMessages.datagramNull);
      return;
    }

    final receivedIp = datagram.address.host;
    // 対象外 IP からのパケットは無視する / Ignore packets from other senders
    if (receivedIp != _targetIp) {
      debugPrint(LogMessages.wrongSourceIp(receivedIp, _targetIp));
      return;
    }

    final rawData = datagram.data;
    debugPrint(LogMessages.packetSize(rawData.length));

    // Salsa20 で復号する。失敗時は例外ではなく空配列が返るので必ず isEmpty を確認する
    // Decrypt with Salsa20. On failure it returns an empty list instead of throwing — always check isEmpty
    final decrypted = GT7Decoder.decodeSalsa20(rawData);
    if (decrypted.isEmpty) {
      // debugPrint(LogMessages.decryptedEmpty);
      return;
    }

    _rawPacketCount++;
    // Hz 計算用にパケット受信時刻を記録する / Record packet arrival time for Hz calculation
    _packetTimestamps.add(DateTime.now().microsecondsSinceEpoch);

    // 初めて受信した、または待機/停止表示のままなら「受信中」に切り替える
    // 毎パケット書き換えると無駄な再ビルドが走るので、変化があるときだけ更新する
    // Switch to "receiving" on the first packet or when still showing waiting/idle.
    // Only update on change to avoid needless rebuilds every packet.
    if (currentIpNotifier.value != receivedIp) {
      currentIpNotifier.value = receivedIp;
      statusNotifier.value = AppStrings.statusReceiving(receivedIp);
      statusTypeNotifier.value = StatusType.receiving;
    } else if (statusTypeNotifier.value != StatusType.receiving) {
      statusNotifier.value = AppStrings.statusReceiving(receivedIp);
      statusTypeNotifier.value = StatusType.receiving;
    }

    // 復号済みバイト列から各値を取り出し、UI に流す
    // 新しいゲージを追加するときはここに Notifier への書き込みを足す
    // Decode fields from the decrypted bytes and push them to the UI.
    // When adding a new gauge, write its Notifier here.
    final packet = GT7Packet.fromBytes(decrypted);
    speedNotifier.value = packet.speedKmh;
    driftAngleNotifier.value = DriftAngleCalculator.calculate(
      velocityX: packet.velocityX,
      velocityZ: packet.velocityZ,
      rotationX: packet.rotationX,
      rotationY: packet.rotationY,
      rotationZ: packet.rotationZ,
      rotationW: packet.rotationW,
    );

    // ドリフト角が合わない原因を調べるため、生の値を約 0.5 秒（30 パケット）ごとにログに出す。
    // 毎パケット出すとログが流れて読めないので間引く。調査が終わったら消してよい
    // Logs raw values every ~0.5 s (30 packets) to investigate the wrong drift angle.
    // Throttled so the log stays readable; safe to remove once the investigation is done
    if (_rawPacketCount % 30 == 0) {
      debugPrint(
        LogMessages.driftDebug(
          speedMs: packet.speedKmh / 3.6,
          vx: packet.velocityX,
          vy: packet.velocityY,
          vz: packet.velocityZ,
          qx: packet.rotationX,
          qy: packet.rotationY,
          qz: packet.rotationZ,
          qw: packet.rotationW,
          angle: driftAngleNotifier.value,
        ),
      );
    }
  }

  // PS5 にハートビート（1 バイト）を送り、テレメトリ送信を続けさせる
  // _heartbeatTimer から 100ms ごとに呼ばれる。途絶えると数秒で受信が止まる
  // 送る文字でパケット種別が決まる: 'A' = Packet A (296B) / 'B' = Packet B (316B) / '~' = Packet C (344B)
  // 送信元ポートは何でもよいため、毎回空きポート（0）で一時ソケットを開いて閉じる
  // Sends a 1-byte heartbeat to the PS5 so it keeps streaming telemetry.
  // Called every 100 ms by _heartbeatTimer; if it stops, packets stop within seconds.
  // The character selects the packet type: 'A' = Packet A (296B) / 'B' = Packet B (316B) / '~' = Packet C (344B)
  // GT7 ignores the source port, so a throwaway socket on an ephemeral port (0) is used each time.
  // 詳細 / Details: docs/gt7_protocol_reference.md
  void _sendHeartbeat() async {
    try {
      final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      try {
        // PS5 のハートビート受付ポート（sendPort = 33739）宛てに送る / Send to the PS5's heartbeat port (sendPort = 33739)
        socket.send('A'.codeUnits, InternetAddress(_targetIp), sendPort);
      } finally {
        socket.close();
      }
    } catch (e) {
      debugPrint(LogMessages.heartbeatFailed(e));
    }
  }

  // 受信を止め、すべての Notifier・Controller を破棄する
  // TelemetryAppScreen の dispose から呼ばれる。呼んだ後はこの service を使わないこと
  // Stops receiving and disposes every Notifier and Controller.
  // Called from TelemetryAppScreen.dispose; don't use this service afterwards.
  void dispose() {
    stopListening();
    driftAngleNotifier.dispose();
    speedNotifier.dispose();
    packetCountNotifier.dispose();
    packetRateNotifier.dispose();
    statusNotifier.dispose();
    statusTypeNotifier.dispose();
    currentIpNotifier.dispose();
    isListeningNotifier.dispose();
    ipController.dispose();
  }
}
