from pathlib import Path

code = r"""import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_tts/flutter_tts.dart';

// UUID เดิมของ ESP32
final Guid serviceUuid =
    Guid('6E400001-B5A3-F393-E0A9-E50E24DCCA9E');
final Guid characteristicUuid =
    Guid('6E400002-B5A3-F393-E0A9-E50E24DCCA9E');

void main() => runApp(const MotorApp());

class MotorApp extends StatelessWidget {
  const MotorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Wolffia RGB Harvester',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080812),
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.cyan,
          brightness: Brightness.dark,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

// -------------------- SPLASH SCREEN --------------------

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();

    _timer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const MotorHomePage(),
          transitionDuration: const Duration(milliseconds: 500),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: FadeTransition(
            opacity: _controller,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.85, end: 1).animate(
                CurvedAnimation(
                  parent: _controller,
                  curve: Curves.easeOutBack,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 205,
                      height: 205,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        gradient: const SweepGradient(
                          colors: [
                            Colors.red,
                            Colors.orange,
                            Colors.yellow,
                            Colors.green,
                            Colors.cyan,
                            Colors.blue,
                            Colors.purple,
                            Colors.pink,
                            Colors.red,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.cyanAccent.withValues(alpha: 0.2),
                            blurRadius: 25,
                            spreadRadius: 3,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: Container(
                          color: const Color(0xFF426B4A),
                          padding: const EdgeInsets.all(8),
                          child: Image.asset(
                            'assets/images/faculty_logo.png',
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.school,
                              color: Colors.white,
                              size: 90,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'คณะเทคโนโลยี',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'มหาวิทยาลัยราชภัฏพิบูลสงคราม',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                    const SizedBox(height: 34),
                    const Text(
                      'WOLFFIA HARVESTER',
                      style: TextStyle(
                        color: Colors.cyanAccent,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'ระบบควบคุมเครื่องเก็บไข่ผำ',
                      style: TextStyle(color: Colors.white60),
                    ),
                    const SizedBox(height: 42),
                    const SizedBox(
                      width: 25,
                      height: 25,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.cyanAccent,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'กำลังเข้าสู่ระบบ...',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -------------------- MAIN CONTROL PAGE --------------------

class MotorHomePage extends StatefulWidget {
  const MotorHomePage({super.key});

  @override
  State<MotorHomePage> createState() => _MotorHomePageState();
}

class _MotorHomePageState extends State<MotorHomePage>
    with SingleTickerProviderStateMixin {
  BluetoothDevice? esp32;
  BluetoothCharacteristic? motorCharacteristic;

  bool isConnected = false;
  bool isScanning = false;
  bool speechEnabled = true;
  bool _scanSuccessAnnounced = false;
  bool _isReadingRssi = false;
  bool _weakSignalAnnounced = false;

  String statusText = 'ยังไม่ได้เชื่อมต่อ';
  List<ScanResult> scanResults = [];

  StreamSubscription<List<ScanResult>>? scanSubscription;
  StreamSubscription<BluetoothConnectionState>? connectionSubscription;
  StreamSubscription<BluetoothAdapterState>? adapterSubscription;

  final FlutterTts _tts = FlutterTts();

  Timer? heartbeatTimer;
  Timer? rssiTimer;

  int propellerSpeed = 150;
  int beltSpeed = 150;
  int? rssi;

  bool propellerActive = false;
  bool beltActive = false;

  late final AnimationController rgbController;

  static const int weakSignalThreshold = -85;
  static const int recoverSignalThreshold = -78;

  @override
  void initState() {
    super.initState();

    rgbController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();

    _initSpeech();
    checkBluetooth();

    adapterSubscription = FlutterBluePlus.adapterState.listen((state) {
      if (!mounted) return;
      if (state != BluetoothAdapterState.on && !isConnected) {
        setState(() => statusText = 'กรุณาเปิด Bluetooth');
      } else if (state == BluetoothAdapterState.on && !isConnected) {
        setState(() => statusText = 'Bluetooth พร้อมใช้งาน');
      }
    });
  }

  Future<void> _initSpeech() async {
    try {
      await _tts.setLanguage('th-TH');
      await _tts.setSpeechRate(0.45);
      await _tts.setVolume(1);
      await _tts.setPitch(1);
    } catch (e) {
      debugPrint('TTS INIT ERROR: $e');
    }
  }

  Future<void> _speak(String message) async {
    if (!speechEnabled) return;
    try {
      await _tts.stop();
      await _tts.speak(message);
    } catch (e) {
      debugPrint('TTS ERROR: $e');
    }
  }

  Future<void> _toggleSpeech(bool value) async {
    if (!mounted) return;
    setState(() => speechEnabled = value);
    if (value) {
      await _speak('เปิดเสียงพูดแล้ว');
    } else {
      await _tts.stop();
    }
  }

  Future<void> _vibrate() async {
    try {
      await HapticFeedback.mediumImpact();
    } catch (e) {
      debugPrint('HAPTIC ERROR: $e');
    }
  }

  Future<void> checkBluetooth() async {
    try {
      final state = await FlutterBluePlus.adapterState.first;
      if (!mounted) return;
      setState(() {
        statusText = state == BluetoothAdapterState.on
            ? 'Bluetooth พร้อมใช้งาน'
            : 'กรุณาเปิด Bluetooth';
      });
    } catch (e) {
      if (mounted) setState(() => statusText = 'ตรวจสอบ Bluetooth ไม่สำเร็จ');
    }
  }

  // -------------------- RSSI --------------------

  void _startRssiMonitor() {
    _stopRssiMonitor();
    if (!mounted) return;
    setState(() {
      rssi = null;
      _weakSignalAnnounced = false;
    });
    _readRssi();
    rssiTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _readRssi(),
    );
  }

  void _stopRssiMonitor() {
    rssiTimer?.cancel();
    rssiTimer = null;
    _isReadingRssi = false;
    if (mounted) {
      setState(() {
        rssi = null;
        _weakSignalAnnounced = false;
      });
    }
  }

  Future<void> _readRssi() async {
    if (!isConnected || esp32 == null || _isReadingRssi) return;
    _isReadingRssi = true;
    try {
      final value = await esp32!.readRssi();
      if (!mounted || !isConnected) return;

      setState(() => rssi = value);

      if (value <= weakSignalThreshold && !_weakSignalAnnounced) {
        _weakSignalAnnounced = true;
        await _vibrate();
        await _speak('คำเตือน สัญญาณบลูทูธอ่อน กรุณาเข้าใกล้เครื่อง');
      } else if (value >= recoverSignalThreshold &&
          _weakSignalAnnounced) {
        _weakSignalAnnounced = false;
        await _speak('สัญญาณบลูทูธกลับมาดีแล้ว');
      }
    } catch (e) {
      debugPrint('RSSI ERROR: $e');
    } finally {
      _isReadingRssi = false;
    }
  }

  String get signalQuality {
    if (!isConnected || rssi == null) return 'ไม่มีสัญญาณ';
    if (rssi! >= -60) return 'ดีมาก';
    if (rssi! >= -70) return 'ดี';
    if (rssi! >= -85) return 'ปานกลาง';
    return 'อ่อน';
  }

  Color get signalColor {
    if (!isConnected || rssi == null) return Colors.grey;
    if (rssi! >= -60) return Colors.greenAccent;
    if (rssi! >= -70) return Colors.lightGreenAccent;
    if (rssi! >= -85) return Colors.orangeAccent;
    return Colors.redAccent;
  }

  IconData get signalIcon {
    if (!isConnected || rssi == null) return Icons.signal_cellular_off;
    if (rssi! >= -60) return Icons.signal_cellular_alt;
    if (rssi! >= -70) return Icons.network_cell;
    if (rssi! >= -85) return Icons.signal_cellular_0_bar;
    return Icons.signal_cellular_0_bar;
  }

  // -------------------- SCAN --------------------

  Future<void> scanForESP32() async {
    if (isScanning) return;

    final adapterState = await FlutterBluePlus.adapterState.first;
    if (adapterState != BluetoothAdapterState.on) {
      if (mounted) setState(() => statusText = 'กรุณาเปิด Bluetooth ก่อน');
      await _speak('กรุณาเปิดบลูทูธเพื่อเชื่อมแอป');
      return;
    }

    if (!mounted) return;
    setState(() {
      isScanning = true;
      scanResults.clear();
      statusText = 'กำลังค้นหา ESP32...';
    });

    _scanSuccessAnnounced = false;
    await _speak('กำลังค้นหา');
    await scanSubscription?.cancel();

    scanSubscription = FlutterBluePlus.scanResults.listen((results) {
      if (!mounted) return;
      final matches = results.where((result) {
        return result.device.platformName.trim() == 'ESP32_MOTOR' ||
            result.advertisementData.advName.trim() == 'ESP32_MOTOR';
      }).toList();

      setState(() => scanResults = matches);

      if (matches.isNotEmpty && !_scanSuccessAnnounced) {
        _scanSuccessAnnounced = true;
        _speak('ค้นหาสำเร็จ');
      }
    });

    try {
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 5),
      );
      await FlutterBluePlus.isScanning
          .where((scanning) => !scanning)
          .first;

      if (!mounted) return;
      setState(() {
        isScanning = false;
        statusText =
            scanResults.isNotEmpty ? 'พบ ESP32_MOTOR' : 'ไม่พบ ESP32_MOTOR';
      });
      if (scanResults.isEmpty) await _speak('ไม่พบ ESP32_MOTOR');
    } catch (e) {
      if (mounted) {
        setState(() {
          isScanning = false;
          statusText = 'สแกนไม่สำเร็จ';
        });
      }
      debugPrint('SCAN ERROR: $e');
    }
  }

  // -------------------- CONNECT --------------------

  Future<void> connectToESP32(BluetoothDevice device) async {
    if (isConnected) return;

    final matched = scanResults.any((result) =>
        result.device.remoteId == device.remoteId &&
        (result.device.platformName.trim() == 'ESP32_MOTOR' ||
            result.advertisementData.advName.trim() == 'ESP32_MOTOR'));

    if (!matched) return;

    final adapterState = await FlutterBluePlus.adapterState.first;
    if (adapterState != BluetoothAdapterState.on) {
      if (mounted) setState(() => statusText = 'กรุณาเปิด Bluetooth ก่อน');
      await _speak('กรุณาเปิดบลูทูธเพื่อเชื่อมแอป');
      return;
    }

    try {
      if (mounted) setState(() => statusText = 'กำลังเชื่อมต่อ...');

      await FlutterBluePlus.stopScan();
      await device.connect(timeout: const Duration(seconds: 15));
      esp32 = device;

      await connectionSubscription?.cancel();
      connectionSubscription = device.connectionState.listen((state) async {
        if (!mounted) return;

        if (state == BluetoothConnectionState.disconnected) {
          final wasConnected = isConnected;
          _stopHeartbeat();
          _stopRssiMonitor();
          setState(() {
            isConnected = false;
            motorCharacteristic = null;
            propellerActive = false;
            beltActive = false;
            propellerSpeed = 0;
            beltSpeed = 0;
            statusText = 'Bluetooth ถูกตัดการเชื่อมต่อ';
          });
          if (wasConnected) {
            await _vibrate();
            await _speak('บลูทูธถูกตัดการเชื่อมต่อ');
          }
        }
      });

      final services = await device.discoverServices();
      BluetoothCharacteristic? found;

      for (final service in services) {
        if (service.uuid == serviceUuid) {
          for (final characteristic in service.characteristics) {
            if (characteristic.uuid == characteristicUuid) {
              found = characteristic;
              break;
            }
          }
        }
        if (found != null) break;
      }

      if (found == null) {
        await device.disconnect();
        if (mounted) {
          setState(() {
            isConnected = false;
            motorCharacteristic = null;
            statusText = 'ไม่พบ Motor Characteristic';
          });
        }
        return;
      }

      motorCharacteristic = found;
      if (!mounted) return;
      setState(() {
        isConnected = true;
        propellerActive = false;
        beltActive = false;
        statusText = 'เชื่อมต่อ ESP32 สำเร็จ';
      });

      await _speak('เชื่อมต่อสำเร็จ');
      await _vibrate();
      _startHeartbeat();
      _startRssiMonitor();
    } catch (e) {
      _stopHeartbeat();
      _stopRssiMonitor();
      if (mounted) {
        setState(() {
          isConnected = false;
          motorCharacteristic = null;
          statusText = 'เชื่อมต่อไม่สำเร็จ';
        });
      }
      await _speak('เชื่อมต่อไม่สำเร็จ');
      debugPrint('CONNECT ERROR: $e');
    }
  }

  // -------------------- COMMANDS --------------------

  Future<void> sendCommand(String command) async {
    final characteristic = motorCharacteristic;
    if (!isConnected || characteristic == null) {
      if (mounted) setState(() => statusText = 'ยังไม่ได้เชื่อมต่อ ESP32');
      return;
    }

    final cmd = command.trim().toUpperCase();
    try {
      await characteristic.write(
        cmd.codeUnits,
        withoutResponse: false,
      );

      if (!mounted) return;
      setState(() {
        if (cmd == 'F' || cmd == 'B' || cmd == 'L' || cmd == 'R') {
          propellerActive = propellerSpeed > 0;
        } else if (cmd == 'S') {
          propellerActive = false;
        } else if (cmd == 'V') {
          beltActive = beltSpeed > 0;
        } else if (cmd == 'X') {
          beltActive = false;
        }
        statusText = 'ส่งคำสั่ง: $cmd';
      });
    } catch (e) {
      if (mounted) setState(() => statusText = 'ส่งคำสั่งไม่สำเร็จ');
      debugPrint('WRITE ERROR: $e');
    }
  }

  Future<void> sendSpeedCommand(String type, int speed) async {
    final characteristic = motorCharacteristic;
    if (!isConnected || characteristic == null) {
      if (mounted) setState(() => statusText = 'ยังไม่ได้เชื่อมต่อ ESP32');
      return;
    }

    final value = speed.clamp(0, 250);
    final prefix = type.trim().toUpperCase();
    if (prefix != 'P' && prefix != 'T') return;

    final command = '$prefix$value';
    try {
      await characteristic.write(
        command.codeUnits,
        withoutResponse: false,
      );
      if (!mounted) return;

      setState(() {
        if (prefix == 'P') {
          propellerSpeed = value;
          if (value == 0) propellerActive = false;
        } else {
          beltSpeed = value;
          if (value == 0) beltActive = false;
        }
        statusText = 'ปรับความเร็ว: $command';
      });
    } catch (e) {
      if (mounted) setState(() => statusText = 'ส่งค่าความเร็วไม่สำเร็จ');
      debugPrint('SPEED ERROR: $e');
    }
  }

  void _startHeartbeat() {
    _stopHeartbeat();
    heartbeatTimer = Timer.periodic(
      const Duration(milliseconds: 900),
      (_) async {
        final characteristic = motorCharacteristic;
        if (!isConnected || characteristic == null) return;
        try {
          await characteristic.write(
            'K'.codeUnits,
            withoutResponse: true,
          );
        } catch (e) {
          debugPrint('HEARTBEAT ERROR: $e');
        }
      },
    );
  }

  void _stopHeartbeat() {
    heartbeatTimer?.cancel();
    heartbeatTimer = null;
  }

  // ส่งหยุดใบพัดและสายพานก่อนสั่งตัดการเชื่อมต่อ
  Future<void> disconnectESP32() async {
    final characteristic = motorCharacteristic;
    if (characteristic != null && isConnected) {
      try {
        await characteristic.write('S'.codeUnits, withoutResponse: false);
        await characteristic.write('X'.codeUnits, withoutResponse: false);
      } catch (e) {
        debugPrint('STOP BEFORE DISCONNECT ERROR: $e');
      }
    }

    _stopHeartbeat();
    _stopRssiMonitor();

    try {
      await esp32?.disconnect();
    } catch (e) {
      debugPrint('DISCONNECT ERROR: $e');
    }

    if (!mounted) return;
    setState(() {
      isConnected = false;
      esp32 = null;
      motorCharacteristic = null;
      propellerActive = false;
      beltActive = false;
      propellerSpeed = 0;
      beltSpeed = 0;
      statusText = 'ตัดการเชื่อมต่อแล้ว';
    });
  }

  // -------------------- UI HELPERS --------------------

  Widget _rgbPanel({required Widget child, double radius = 18}) {
    return AnimatedBuilder(
      animation: rgbController,
      builder: (_, __) => Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: SweepGradient(
            transform: GradientRotation(rgbController.value * 2 * math.pi),
            colors: const [
              Colors.red,
              Colors.orange,
              Colors.yellow,
              Colors.green,
              Colors.cyan,
              Colors.blue,
              Colors.purple,
              Colors.pink,
              Colors.red,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.purple.withValues(alpha: 0.18),
              blurRadius: 12,
            ),
          ],
        ),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF10101D),
            borderRadius: BorderRadius.circular(radius - 2),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.cyanAccent, size: 23),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _motorButton({
    required IconData icon,
    required String label,
    required String command,
    Color color = Colors.cyanAccent,
    double size = 90,
  }) {
    return SizedBox(
      width: size,
      height: size,
      child: ElevatedButton(
        onPressed: () => sendCommand(command),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF19192A),
          foregroundColor: color,
          elevation: 8,
          shadowColor: color.withValues(alpha: 0.45),
          shape: CircleBorder(
            side: BorderSide(color: color, width: 1.5),
          ),
          padding: EdgeInsets.zero,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 35),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stopButton() {
    return SizedBox(
      width: 90,
      height: 90,
      child: ElevatedButton(
        onPressed: () => sendCommand('S'),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF35101D),
          foregroundColor: Colors.redAccent,
          shape: const CircleBorder(
            side: BorderSide(color: Colors.redAccent, width: 2),
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.stop, size: 38),
            Text(
              'หยุด',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _speedSlider({
    required String title,
    required String subtitle,
    required int speed,
    required Color color,
    required ValueChanged<double> onChanged,
    required ValueChanged<double> onChangeEnd,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF171725),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: 0.65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'ความเร็วปัจจุบัน',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$speed',
                    style: TextStyle(
                      color: color,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 5, left: 4),
                    child: Text(
                      '/ 250',
                      style: TextStyle(color: Colors.white54, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: color,
              inactiveTrackColor: Colors.white12,
              thumbColor: color,
              overlayColor: color.withValues(alpha: 0.15),
              trackHeight: 5,
              thumbShape:
                  const RoundSliderThumbShape(enabledThumbRadius: 9),
            ),
            child: Slider(
              min: 0,
              max: 250,
              divisions: 250,
              value: speed.clamp(0, 250).toDouble(),
              label: '$speed',
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            ),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('0', style: TextStyle(color: Colors.white54, fontSize: 11)),
              Text('125', style: TextStyle(color: Colors.white54, fontSize: 11)),
              Text('250', style: TextStyle(color: Colors.white54, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  // -------------------- BUILD --------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF080812),
        centerTitle: true,
        title: const Text(
          'WOLFFIA RGB',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(signalIcon, color: signalColor, size: 20),
                      const SizedBox(width: 4),
                      Text(
                        !isConnected || rssi == null ? '-- dBm' : '$rssi dBm',
                        style: TextStyle(
                          color: signalColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    signalQuality,
                    style: TextStyle(color: signalColor, fontSize: 9),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: rgbController,
          builder: (_, child) => Container(
            margin: const EdgeInsets.fromLTRB(8, 5, 8, 8),
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: SweepGradient(
                transform: GradientRotation(rgbController.value * 2 * math.pi),
                colors: const [
                  Colors.red,
                  Colors.orange,
                  Colors.yellow,
                  Colors.green,
                  Colors.cyan,
                  Colors.blue,
                  Colors.purple,
                  Colors.pink,
                  Colors.red,
                ],
              ),
            ),
            child: child,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0C0C17),
              borderRadius: BorderRadius.circular(20),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  const Text(
                    'SMART HARVESTER CONTROL',
                    style: TextStyle(
                      color: Colors.cyanAccent,
                      fontSize: 12,
                      letterSpacing: 2,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),

                  _rgbPanel(
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        children: [
                          Icon(
                            isConnected
                                ? Icons.bluetooth_connected
                                : Icons.bluetooth_disabled,
                            size: 38,
                            color: isConnected
                                ? Colors.greenAccent
                                : Colors.grey,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            statusText,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isConnected
                                  ? Colors.greenAccent
                                  : Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  _rgbPanel(
                    child: SwitchListTile(
                      value: speechEnabled,
                      onChanged: _toggleSpeech,
                      activeThumbColor: Colors.cyanAccent,
                      secondary: Icon(
                        speechEnabled ? Icons.volume_up : Icons.volume_off,
                        color: Colors.cyanAccent,
                      ),
                      title: const Text('เสียงพูดแจ้งเตือน'),
                      subtitle: Text(
                        speechEnabled ? 'เปิดใช้งานเสียงภาษาไทย' : 'ปิดเสียงพูด',
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),

                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: isScanning ? null : scanForESP32,
                          icon: const Icon(Icons.search),
                          label: Text(
                            isScanning ? 'กำลังค้นหา...' : 'ค้นหา ESP32',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF172B42),
                            foregroundColor: Colors.cyanAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: isConnected ? disconnectESP32 : null,
                          icon: const Icon(Icons.bluetooth_disabled),
                          label: const Text('ตัดการเชื่อมต่อ'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF351522),
                            foregroundColor: Colors.redAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (scanResults.isNotEmpty)
                    Container(
                      constraints: const BoxConstraints(maxHeight: 150),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: scanResults.length,
                        itemBuilder: (context, index) {
                          final result = scanResults[index];
                          final device = result.device;
                          final name = device.platformName.isNotEmpty
                              ? device.platformName
                              : result.advertisementData.advName;
                          if (name.trim() != 'ESP32_MOTOR') {
                            return const SizedBox.shrink();
                          }
                          return ListTile(
                            leading: const Icon(
                              Icons.bluetooth,
                              color: Colors.cyanAccent,
                            ),
                            title: const Text('ESP32_MOTOR'),
                            subtitle: Text(device.remoteId.str),
                            trailing: ElevatedButton(
                              onPressed: isConnected
                                  ? null
                                  : () => connectToESP32(device),
                              child: const Text('เชื่อมต่อ'),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 20),

                  // PROPELLERS M1 + M2
                  _rgbPanel(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          _sectionTitle('มอเตอร์ใบพัด', Icons.air),
                          const SizedBox(height: 5),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'PROPELLER M1 + M2',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 11,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          _motorButton(
                            icon: Icons.keyboard_arrow_up,
                            label: 'เดินหน้า',
                            command: 'F',
                          ),
                          const SizedBox(height: 15),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _motorButton(
                                icon: Icons.keyboard_arrow_left,
                                label: 'ซ้าย',
                                command: 'L',
                              ),
                              const SizedBox(width: 12),
                              _stopButton(),
                              const SizedBox(width: 12),
                              _motorButton(
                                icon: Icons.keyboard_arrow_right,
                                label: 'ขวา',
                                command: 'R',
                              ),
                            ],
                          ),
                          const SizedBox(height: 15),
                          _motorButton(
                            icon: Icons.keyboard_arrow_down,
                            label: 'ถอยหลัง',
                            command: 'B',
                          ),
                          const SizedBox(height: 20),
                          _speedSlider(
                            title: 'PROPELLER SPEED',
                            subtitle: 'ปรับความเร็วใบพัด M1 และ M2 พร้อมกัน',
                            speed: propellerSpeed,
                            color: Colors.cyanAccent,
                            onChanged: (value) {
                              setState(() => propellerSpeed = value.round());
                            },
                            onChangeEnd: (value) =>
                                sendSpeedCommand('P', value.round()),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // CONVEYOR M3
                  _rgbPanel(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          _sectionTitle(
                            'มอเตอร์สายพาน',
                            Icons.settings_ethernet,
                          ),
                          const SizedBox(height: 5),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'CONVEYOR BELT M3',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 11,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => sendCommand('V'),
                                  icon: const Icon(Icons.play_arrow),
                                  label: const Text('เปิดสายพาน'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF123D2B),
                                    foregroundColor: Colors.greenAccent,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 15,
                                    ),
                                    side: const BorderSide(
                                      color: Colors.greenAccent,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => sendCommand('X'),
                                  icon: const Icon(Icons.stop),
                                  label: const Text('ปิดสายพาน'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF3A1421),
                                    foregroundColor: Colors.redAccent,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 15,
                                    ),
                                    side: const BorderSide(
                                      color: Colors.redAccent,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _speedSlider(
                            title: 'CONVEYOR SPEED',
                            subtitle: 'ปรับความเร็วสายพาน M3 แยกอิสระ',
                            speed: beltSpeed,
                            color: Colors.greenAccent,
                            onChanged: (value) {
                              setState(() => beltSpeed = value.round());
                            },
                            onChangeEnd: (value) =>
                                sendSpeedCommand('T', value.round()),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'WOLFFIA HARVESTER SYSTEM',
                    style: TextStyle(
                      color: Colors.white38,
                      fontSize: 10,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'RGB GAMING CONTROL INTERFACE',
                    style: TextStyle(
                      color: Colors.purpleAccent,
                      fontSize: 9,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _stopHeartbeat();
    rssiTimer?.cancel();
    rgbController.dispose();
    scanSubscription?.cancel();
    connectionSubscription?.cancel();
    adapterSubscription?.cancel();
    _tts.stop();
    super.dispose();
  }
}
"""

path = Path("/mnt/data/main.dart")
path.write_text(code, encoding="utf-8")
print(f"สร้างไฟล์ main.dart เรียบร้อย: {path}")
print(f"จำนวนบรรทัด: {len(code.splitlines())}")
