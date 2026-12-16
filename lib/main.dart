from pathlib import Path

code = r'''import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_tts/flutter_tts.dart';

// ======================================================
// ESP32 BLE UUID (คงค่าเดิม)
// ======================================================

final Guid serviceUuid = Guid(
  "6E400001-B5A3-F393-E0A9-E50E24DCCA9E",
);

final Guid characteristicUuid = Guid(
  "6E400002-B5A3-F393-E0A9-E50E24DCCA9E",
);

void main() {
  runApp(const MotorApp());
}

class MotorApp extends StatelessWidget {
  const MotorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Wolffia RGB Harvester",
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

// ======================================================
// SPLASH SCREEN - หน้าเปิดแอป
// ต้องวางโลโก้ไว้ที่ assets/images/faculty_logo.png
// ======================================================

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _splashController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();

    _splashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _splashController,
      curve: Curves.easeIn,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.82,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _splashController,
        curve: Curves.easeOutBack,
      ),
    );

    _splashController.forward();

    _navigationTimer = Timer(
      const Duration(seconds: 3),
      () {
        if (!mounted) return;

        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const MotorHomePage(),
            transitionDuration: const Duration(milliseconds: 650),
            transitionsBuilder: (_, animation, __, child) {
              return FadeTransition(
                opacity: animation,
                child: child,
              );
            },
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _splashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080812),
      body: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: _splashController,
            builder: (context, child) {
              return FadeTransition(
                opacity: _fadeAnimation,
                child: Transform.scale(
                  scale: _scaleAnimation.value,
                  child: child,
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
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
                          color: Colors.cyanAccent.withValues(alpha: 0.22),
                          blurRadius: 28,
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
                          errorBuilder: (context, error, stackTrace) {
                            return const Center(
                              child: Icon(
                                Icons.school,
                                color: Colors.white,
                                size: 90,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'คณะเทคโนโลยี',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'มหาวิทยาลัยราชภัฏพิบูลสงคราม',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 34),
                  const Text(
                    'WOLFFIA HARVESTER',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.cyanAccent,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'ระบบควบคุมเครื่องเก็บไข่ผำ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 14,
                    ),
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
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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

  String statusText = "ยังไม่ได้เชื่อมต่อ";

  List<ScanResult> scanResults = [];

  StreamSubscription<List<ScanResult>>? scanSubscription;
  StreamSubscription<BluetoothConnectionState>? connectionSubscription;
  StreamSubscription<BluetoothAdapterState>? _adapterSubscription;

  final FlutterTts _flutterTts = FlutterTts();

  bool speechEnabled = true;
  bool _scanSuccessAnnounced = false;

  Timer? _heartbeatTimer;
  Timer? _failsafeSyncTimer;
  Timer? _rssiTimer;

  DateTime? _lastCommandSentAt;

  int propellerSpeed = 150;
  int beltSpeed = 150;

  bool _propellerActive = false;
  bool _beltActive = false;

  int? _rssi;
  bool _weakSignalAnnounced = false;
  bool _isReadingRssi = false;

  static const int weakSignalThreshold = -85;
  static const int recoverSignalThreshold = -78;

  late AnimationController _rgbController;

  // ======================================================
  // SPEECH
  // ======================================================

  Future<void> _initSpeech() async {
    try {
      await _flutterTts.setLanguage('th-TH');
      await _flutterTts.setSpeechRate(0.45);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
    } catch (e) {
      debugPrint('TTS INIT ERROR: $e');
    }
  }

  Future<void> _speak(String message) async {
    if (!speechEnabled) return;

    try {
      await _flutterTts.stop();
      await _flutterTts.speak(message);
    } catch (e) {
      debugPrint('TTS ERROR: $e');
    }
  }

  Future<void> _toggleSpeech(bool enabled) async {
    if (!mounted) return;

    setState(() {
      speechEnabled = enabled;
    });

    if (enabled) {
      await _speak('เปิดเสียงพูดแล้ว');
    } else {
      await _flutterTts.stop();
    }
  }

  // ======================================================
  // VIBRATION
  // ======================================================

  Future<void> _vibrateOnce() async {
    try {
      await HapticFeedback.mediumImpact();
    } catch (e) {
      debugPrint('VIBRATION ERROR: $e');
    }
  }

  // ======================================================
  // BLUETOOTH RSSI MONITOR
  // ======================================================

  void _startRssiMonitor() {
    _stopRssiMonitor();

    if (!mounted) return;

    setState(() {
      _rssi = null;
      _weakSignalAnnounced = false;
    });

    _readRssi();

    _rssiTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        _readRssi();
      },
    );
  }

  void _stopRssiMonitor() {
    _rssiTimer?.cancel();
    _rssiTimer = null;
    _isReadingRssi = false;

    if (mounted) {
      setState(() {
        _rssi = null;
        _weakSignalAnnounced = false;
      });
    }
  }

  Future<void> _readRssi() async {
    if (!isConnected || esp32 == null) return;
    if (_isReadingRssi) return;

    _isReadingRssi = true;

    try {
      final value = await esp32!.readRssi();

      if (!mounted || !isConnected) return;

      setState(() {
        _rssi = value;
      });

      if (value <= weakSignalThreshold && !_weakSignalAnnounced) {
        _weakSignalAnnounced = true;
        await _vibrateOnce();
        await _speak(
          'คำเตือน สัญญาณบลูทูธอ่อน กรุณาเข้าใกล้เครื่อง',
        );
      }

      if (value >= recoverSignalThreshold && _weakSignalAnnounced) {
        _weakSignalAnnounced = false;
        await _speak('สัญญาณบลูทูธกลับมาดีแล้ว');
      }
    } catch (e) {
      debugPrint('RSSI ERROR: $e');
    } finally {
      _isReadingRssi = false;
    }
  }

  String get _signalQuality {
    if (!isConnected || _rssi == null) return 'ไม่มีสัญญาณ';
    if (_rssi! >= -60) return 'ดีมาก';
    if (_rssi! >= -70) return 'ดี';
    if (_rssi! >= -85) return 'ปานกลาง';
    return 'อ่อน';
  }

  Color get _signalColor {
    if (!isConnected || _rssi == null) return Colors.grey;
    if (_rssi! >= -60) return Colors.greenAccent;
    if (_rssi! >= -70) return Colors.lightGreenAccent;
    if (_rssi! >= -85) return Colors.orangeAccent;
    return Colors.redAccent;
  }

  // ใช้ไอคอน Material ที่รองรับทั่วไป ป้องกัน undefined_getter
  IconData get _signalIcon {
    if (!isConnected || _rssi == null) {
      return Icons.signal_cellular_off;
    }
    if (_rssi! >= -60) return Icons.signal_cellular_alt;
    if (_rssi! >= -70) return Icons.network_cell;
    if (_rssi! >= -85) return Icons.signal_cellular_connected_no_internet_4_bar;
    return Icons.signal_cellular_0_bar;
  }

  // ======================================================
  // INIT
  // ======================================================

  @override
  void initState() {
    super.initState();

    _rgbController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();

    _initSpeech();
    _startFailsafeSyncWatcher();
    checkBluetooth();

    _adapterSubscription = FlutterBluePlus.adapterState.listen((state) {
      if (!mounted) return;

      final isOn = state == BluetoothAdapterState.on;

      setState(() {
        if (!isOn && !isConnected) {
          statusText = 'กรุณาเปิด Bluetooth';
        }
        if (isOn && !isConnected) {
          statusText = 'Bluetooth พร้อมใช้งาน';
        }
      });
    });
  }

  // ======================================================
  // FAILSAFE
  // ======================================================

  void _startFailsafeSyncWatcher() {
    _failsafeSyncTimer?.cancel();

    _failsafeSyncTimer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) {
        if (!mounted || !isConnected) return;
        if (!_propellerActive && !_beltActive) return;
        if (_lastCommandSentAt == null) return;

        final elapsedMs = DateTime.now()
            .difference(_lastCommandSentAt!)
            .inMilliseconds;

        if (elapsedMs >= 2000) {
          setState(() {
            _propellerActive = false;
            _beltActive = false;
            propellerSpeed = 0;
            beltSpeed = 0;
            statusText = "Failsafe Timeout: รีเซ็ตความเร็วเป็น 0";
          });
        }
      },
    );
  }

  // ======================================================
  // HEARTBEAT
  // ======================================================

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();

    _heartbeatTimer = Timer.periodic(
      const Duration(milliseconds: 900),
      (_) async {
        if (!isConnected || motorCharacteristic == null) return;

        try {
          await motorCharacteristic!.write(
            "K".codeUnits,
            withoutResponse: true,
          );
          _lastCommandSentAt = DateTime.now();
        } catch (e) {
          debugPrint('HEARTBEAT ERROR: $e');
        }
      },
    );
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  // ======================================================
  // CHECK BLUETOOTH
  // ======================================================

  Future<void> checkBluetooth() async {
    try {
      final state = await FlutterBluePlus.adapterState.first;
      if (!mounted) return;

      setState(() {
        statusText = state == BluetoothAdapterState.on
            ? "Bluetooth พร้อมใช้งาน"
            : "กรุณาเปิด Bluetooth";
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        statusText = "ตรวจสอบ Bluetooth ไม่สำเร็จ";
      });
    }
  }

  // ======================================================
  // SCAN ONLY ESP32_MOTOR
  // ======================================================

  Future<void> scanForESP32() async {
    if (isScanning) return;

    final bluetoothState = await FlutterBluePlus.adapterState.first;

    if (bluetoothState != BluetoothAdapterState.on) {
      if (mounted) {
        setState(() {
          statusText = "กรุณาเปิด Bluetooth ก่อน";
        });
      }
      await _speak("กรุณาเปิดบลูทูธเพื่อเชื่อมแอป");
      return;
    }

    if (!mounted) return;

    setState(() {
      isScanning = true;
      scanResults.clear();
      statusText = "กำลังค้นหา ESP32...";
    });

    _scanSuccessAnnounced = false;
    await _speak("กำลังค้นหา");
    await scanSubscription?.cancel();

    scanSubscription = FlutterBluePlus.scanResults.listen((results) {
      if (!mounted) return;

      final filteredResults = results.where((result) {
        final platformName = result.device.platformName.trim();
        final advertisedName = result.advertisementData.advName.trim();

        return platformName == "ESP32_MOTOR" ||
            advertisedName == "ESP32_MOTOR";
      }).toList();

      setState(() {
        scanResults = filteredResults;
      });

      if (filteredResults.isNotEmpty && !_scanSuccessAnnounced) {
        _scanSuccessAnnounced = true;
        _speak("ค้นหาสำเร็จ");
      }
    });

    try {
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 5),
      );

      await FlutterBluePlus.isScanning
          .where((scanning) => scanning == false)
          .first;

      if (!mounted) return;

      setState(() {
        isScanning = false;
        statusText = scanResults.isNotEmpty
            ? "พบ ESP32_MOTOR"
            : "ไม่พบ ESP32_MOTOR";
      });

      if (scanResults.isEmpty) {
        await _speak("ไม่พบ ESP32_MOTOR");
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isScanning = false;
          statusText = "สแกนไม่สำเร็จ";
        });
      }
      debugPrint("SCAN ERROR: $e");
    }
  }

  // ======================================================
  // CONNECT ESP32
  // ======================================================

  Future<void> connectToESP32(BluetoothDevice device) async {
    final matched = scanResults.any((result) {
      return result.device.remoteId == device.remoteId &&
          (result.device.platformName.trim() == "ESP32_MOTOR" ||
              result.advertisementData.advName.trim() == "ESP32_MOTOR");
    });

    if (!matched || isConnected) return;

    final bluetoothState = await FlutterBluePlus.adapterState.first;

    if (bluetoothState != BluetoothAdapterState.on) {
      if (mounted) {
        setState(() {
          statusText = "กรุณาเปิด Bluetooth ก่อน";
        });
      }
      await _speak("กรุณาเปิดบลูทูธเพื่อเชื่อมแอป");
      return;
    }

    try {
      if (mounted) {
        setState(() {
          statusText = "กำลังเชื่อมต่อ...";
        });
      }

      await FlutterBluePlus.stopScan();
      await device.connect(timeout: const Duration(seconds: 15));
      esp32 = device;

      await connectionSubscription?.cancel();

      connectionSubscription = device.connectionState.listen((state) async {
        if (!mounted) return;

        if (state == BluetoothConnectionState.connected) {
          setState(() {
            isConnected = true;
            _propellerActive = false;
            _beltActive = false;
            statusText = "เชื่อมต่อ ESP32 แล้ว";
          });
        }

        if (state == BluetoothConnectionState.disconnected) {
          final wasConnected = isConnected;

          _stopHeartbeat();
          _stopRssiMonitor();

          setState(() {
            isConnected = false;
            motorCharacteristic = null;
            _propellerActive = false;
            _beltActive = false;
            propellerSpeed = 0;
            beltSpeed = 0;
            statusText = "Bluetooth ถูกตัดการเชื่อมต่อ";
          });

          if (wasConnected) {
            await _vibrateOnce();
            await _speak("บลูทูธถูกตัดการเชื่อมต่อ");
          }
        }
      });

      final services = await device.discoverServices();
      BluetoothCharacteristic? foundCharacteristic;

      for (final service in services) {
        if (service.uuid == serviceUuid) {
          for (final characteristic in service.characteristics) {
            if (characteristic.uuid == characteristicUuid) {
              foundCharacteristic = characteristic;
              break;
            }
          }
        }
      }

      if (foundCharacteristic == null) {
        _stopHeartbeat();
        _stopRssiMonitor();

        if (mounted) {
          setState(() {
            statusText = "ไม่พบ Motor Characteristic";
            isConnected = false;
          });
        }

        await device.disconnect();
        return;
      }

      motorCharacteristic = foundCharacteristic;
      _lastCommandSentAt = DateTime.now();

      if (mounted) {
        setState(() {
          isConnected = true;
          _propellerActive = false;
          _beltActive = false;
          statusText = "เชื่อมต่อ ESP32 สำเร็จ";
        });
      }

      await _speak("เชื่อมต่อสำเร็จ");
      await _vibrateOnce();

      _startHeartbeat();
      _startRssiMonitor();
    } catch (e) {
      _stopHeartbeat();
      _stopRssiMonitor();

      if (mounted) {
        setState(() {
          isConnected = false;
          motorCharacteristic = null;
          statusText = "เชื่อมต่อไม่สำเร็จ";
        });
      }

      await _speak("เชื่อมต่อไม่สำเร็จ");
      debugPrint("CONNECT ERROR: $e");
    }
  }

  // ======================================================
  // SEND COMMAND
  // ======================================================

  Future<void> sendCommand(String command) async {
    if (!isConnected || motorCharacteristic == null) {
      if (mounted) {
        setState(() {
          statusText = "ยังไม่ได้เชื่อมต่อ ESP32";
        });
      }
      return;
    }

    final upperCmd = command.trim().toUpperCase();

    try {
      await motorCharacteristic!.write(
        upperCmd.codeUnits,
        withoutResponse: false,
      );

      _lastCommandSentAt = DateTime.now();

      if (!mounted) return;

      setState(() {
        if (upperCmd == "F" ||
            upperCmd == "B" ||
            upperCmd == "L" ||
            upperCmd == "R") {
          _propellerActive = propellerSpeed > 0;
        } else if (upperCmd == "S") {
          _propellerActive = false;
        } else if (upperCmd == "V") {
          _beltActive = beltSpeed > 0;
        } else if (upperCmd == "X") {
          _beltActive = false;
        }

        statusText = "ส่งคำสั่ง: $upperCmd";
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          statusText = "ส่งคำสั่งไม่สำเร็จ";
        });
      }
      debugPrint("WRITE ERROR: $e");
    }
  }

  // ======================================================
  // SEND SPEED COMMAND
  // ======================================================

  Future<void> sendSpeedCommand(String type, int speed) async {
    if (!isConnected || motorCharacteristic == null) {
      if (mounted) {
        setState(() {
          statusText = "ยังไม่ได้เชื่อมต่อ ESP32";
        });
      }
      return;
    }

    final clampedSpeed = speed.clamp(0, 250);
    final upperType = type.trim().toUpperCase();

    try {
      final command = "$upperType$clampedSpeed";

      await motorCharacteristic!.write(
        command.codeUnits,
        withoutResponse: false,
      );

      _lastCommandSentAt = DateTime.now();

      if (!mounted) return;

      setState(() {
        if (upperType == "P") {
          propellerSpeed = clampedSpeed;
          if (clampedSpeed == 0) _propellerActive = false;
        } else if (upperType == "T") {
          beltSpeed = clampedSpeed;
          if (clampedSpeed == 0) _beltActive = false;
        }

        statusText = "ปรับความเร็ว: $command";
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          statusText = "ส่งค่าความเร็วไม่สำเร็จ";
        });
      }
      debugPrint("SPEED ERROR: $e");
    }
  }

  // ======================================================
  // DISCONNECT
  // ======================================================

  Future<void> disconnectESP32() async {
    _stopHeartbeat();
    _stopRssiMonitor();

    try {
      await sendCommand("S");
      await sendCommand("X");
      await esp32?.disconnect();
    } catch (e) {
      debugPrint("DISCONNECT ERROR: $e");
    }

    if (!mounted) return;

    setState(() {
      isConnected = false;
      esp32 = null;
      motorCharacteristic = null;
      _propellerActive = false;
      _beltActive = false;
      propellerSpeed = 0;
      beltSpeed = 0;
      statusText = "ตัดการเชื่อมต่อแล้ว";
    });
  }

  // ======================================================
  // RGB PANEL
  // ======================================================

  Widget rgbPanel({
    required Widget child,
    double radius = 18,
  }) {
    return AnimatedBuilder(
      animation: _rgbController,
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: SweepGradient(
              transform: GradientRotation(
                _rgbController.value * 2 * math.pi,
              ),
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
                color: Colors.purple.withValues(alpha: 0.20),
                blurRadius: 12,
                spreadRadius: 1,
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
        );
      },
    );
  }

  // ======================================================
  // SECTION TITLE
  // ======================================================

  Widget sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.cyanAccent, size: 23),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }

  // ======================================================
  // MOTOR BUTTON
  // ======================================================

  Widget motorButton({
    required IconData icon,
    required String text,
    required String command,
    double size = 90,
    Color color = Colors.cyan,
  }) {
    return SizedBox(
      width: size,
      height: size,
      child: ElevatedButton(
        onPressed: () {
          sendCommand(command);
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF19192A),
          foregroundColor: color,
          elevation: 8,
          shadowColor: color.withValues(alpha: 0.5),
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
              text,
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

  // ======================================================
  // STOP BUTTON
  // ======================================================

  Widget stopButton() {
    return SizedBox(
      width: 90,
      height: 90,
      child: ElevatedButton(
        onPressed: () {
          sendCommand("S");
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF35101D),
          foregroundColor: Colors.redAccent,
          elevation: 10,
          shadowColor: Colors.red,
          shape: const CircleBorder(
            side: BorderSide(color: Colors.redAccent, width: 2),
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.stop, size: 38),
            Text(
              "หยุด",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ======================================================
  // SPEED SLIDER
  // ======================================================

  Widget speedSlider({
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
        border: Border.all(
          color: color.withValues(alpha: 0.65),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.10),
            blurRadius: 10,
          ),
        ],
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
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                "ความเร็วปัจจุบัน",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "$speed",
                    style: TextStyle(
                      color: color,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 5, left: 4),
                    child: Text(
                      "/ 250",
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 13,
                      ),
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
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 9,
              ),
            ),
            child: Slider(
              min: 0,
              max: 250,
              divisions: 250,
              value: speed.clamp(0, 250).toDouble(),
              label: "$speed",
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            ),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("0", style: TextStyle(color: Colors.white54, fontSize: 11)),
              Text("125", style: TextStyle(color: Colors.white54, fontSize: 11)),
              Text("250", style: TextStyle(color: Colors.white54, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  // ======================================================
  // BUILD - หน้าควบคุมเดิม
  // ======================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080812),
      appBar: AppBar(
        backgroundColor: const Color(0xFF080812),
        centerTitle: true,
        title: const Text(
          "WOLFFIA RGB",
          style: TextStyle(
            color: Colors.white,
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
                      Icon(_signalIcon, color: _signalColor, size: 20),
                      const SizedBox(width: 4),
                      Text(
                        _rssi == null || !isConnected ? '-- dBm' : '$_rssi dBm',
                        style: TextStyle(
                          color: _signalColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    _signalQuality,
                    style: TextStyle(color: _signalColor, fontSize: 9),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _rgbController,
          builder: (context, _) {
            return Container(
              margin: const EdgeInsets.fromLTRB(8, 5, 8, 8),
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: SweepGradient(
                  transform: GradientRotation(
                    _rgbController.value * 2 * math.pi,
                  ),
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
                    color: Colors.cyan.withValues(alpha: 0.12),
                    blurRadius: 15,
                  ),
                ],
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
                        "SMART HARVESTER CONTROL",
                        style: TextStyle(
                          color: Colors.cyanAccent,
                          fontSize: 12,
                          letterSpacing: 2,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 15),

                      // CONNECTION STATUS
                      rgbPanel(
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

                      // SPEECH SWITCH
                      rgbPanel(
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
                            speechEnabled
                                ? 'เปิดใช้งานเสียงภาษาไทย'
                                : 'ปิดเสียงพูด',
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),

                      // SCAN AND DISCONNECT BUTTONS
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: isScanning ? null : scanForESP32,
                              icon: const Icon(Icons.search),
                              label: Text(
                                isScanning ? "กำลังค้นหา..." : "ค้นหา ESP32",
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
                              label: const Text("ตัดการเชื่อมต่อ"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF351522),
                                foregroundColor: Colors.redAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // SHOW ONLY ESP32_MOTOR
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

                              if (name.trim() != "ESP32_MOTOR") {
                                return const SizedBox.shrink();
                              }

                              return ListTile(
                                leading: const Icon(
                                  Icons.bluetooth,
                                  color: Colors.cyanAccent,
                                ),
                                title: const Text("ESP32_MOTOR"),
                                subtitle: Text(device.remoteId.str),
                                trailing: ElevatedButton(
                                  onPressed: () {
                                    connectToESP32(device);
                                  },
                                  child: const Text("เชื่อมต่อ"),
                                ),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 20),

                      // PROPELLER CONTROL
                      rgbPanel(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              sectionTitle("มอเตอร์ใบพัด", Icons.air),
                              const SizedBox(height: 5),
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "PROPELLER M1 + M2",
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 11,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              motorButton(
                                icon: Icons.keyboard_arrow_up,
                                text: "เดินหน้า",
                                command: "F",
                              ),
                              const SizedBox(height: 15),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  motorButton(
                                    icon: Icons.keyboard_arrow_left,
                                    text: "ซ้าย",
                                    command: "L",
                                  ),
                                  const SizedBox(width: 12),
                                  stopButton(),
                                  const SizedBox(width: 12),
                                  motorButton(
                                    icon: Icons.keyboard_arrow_right,
                                    text: "ขวา",
                                    command: "R",
                                  ),
                                ],
                              ),
                              const SizedBox(height: 15),
                              motorButton(
                                icon: Icons.keyboard_arrow_down,
                                text: "ถอยหลัง",
                                command: "B",
                              ),
                              const SizedBox(height: 20),
                              speedSlider(
                                title: "PROPELLER SPEED",
                                subtitle: "ปรับความเร็วใบพัด M1 และ M2 พร้อมกัน",
                                speed: propellerSpeed,
                                color: Colors.cyanAccent,
                                onChanged: (value) {
                                  setState(() {
                                    propellerSpeed = value.round();
                                  });
                                },
                                onChangeEnd: (value) {
                                  sendSpeedCommand("P", value.round());
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // CONVEYOR CONTROL
                      rgbPanel(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              sectionTitle("มอเตอร์สายพาน", Icons.conveyor_belt),
                              const SizedBox(height: 5),
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "CONVEYOR BELT M3",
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
                                      onPressed: () {
                                        sendCommand("V");
                                      },
                                      icon: const Icon(Icons.play_arrow),
                                      label: const Text("เปิดสายพาน"),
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
                                      onPressed: () {
                                        sendCommand("X");
                                      },
                                      icon: const Icon(Icons.stop),
                                      label: const Text("ปิดสายพาน"),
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
                              speedSlider(
                                title: "CONVEYOR SPEED",
                                subtitle: "ปรับความเร็วสายพาน M3 แยกอิสระ",
                                speed: beltSpeed,
                                color: Colors.greenAccent,
                                onChanged: (value) {
                                  setState(() {
                                    beltSpeed = value.round();
                                  });
                                },
                                onChangeEnd: (value) {
                                  sendSpeedCommand("T", value.round());
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        "WOLFFIA HARVESTER SYSTEM",
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: 10,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "RGB GAMING CONTROL INTERFACE",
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
            );
          },
        ),
      ),
    );
  }

  // ======================================================
  // DISPOSE
  // ======================================================

  @override
  void dispose() {
    _stopHeartbeat();
    _failsafeSyncTimer?.cancel();
    _rssiTimer?.cancel();
    _rgbController.dispose();

    scanSubscription?.cancel();
    connectionSubscription?.cancel();
    _adapterSubscription?.cancel();

    _flutterTts.stop();

    super.dispose();
  }
}
'''

path = Path("/mnt/data/main.dart")
path.write_text(code, encoding="utf-8")
print(f"สร้างไฟล์เรียบร้อย: {path} ({len(code.splitlines())} บรรทัด)")
