const int receivePort = 33740;
const int sendPort = 33739;
const String defaultIp = '192.168.0.0';
const String prefIpKey = 'gt7_drift_ps5_ip';

// これより遅いとドリフト角を出さない（m/s）。2 m/s ≒ 7 km/h
// Below this speed no drift angle is reported (m/s). 2 m/s ≈ 7 km/h
const double driftMinSpeedMs = 2.0;

// メーターの最大目盛り（度）。これを超える角度は振り切れ表示になる
// Full-scale value of the meter in degrees; larger angles pin the needle at the end
const double driftGaugeMaxDeg = 90;
