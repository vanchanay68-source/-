import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

// ======================================================
// ESP32 BLE UUID
// ======================================================

final Guid serviceUuid = Guid(
  "6E400001-B5A3-F393-E0A9-E50E24DCCA9E",
);

final Guid characteristicUuid = Guid(
  "6E400002-B5A3-F393-E0A9-E50E24DCCA9E",
);

// ======================================================
// MAIN
// ======================================================

void main() {
  runApp(const MotorApp());
}

// ======================================================
// APP
// ======================================================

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
      home: const MotorHomePage(),
    );
  }
}

// ======================================================
// HOME PAGE
// ======================================================

class MotorHomePage extends StatefulWidget {
  const MotorHomePage({super.key});

  @override
  State<MotorHomePage> createState() =>
      _MotorHomePageState();
}

// ======================================================
// STATE
// ======================================================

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

  Timer? _heartbeatTimer;
  Timer? _failsafeSyncTimer;
  DateTime? _lastCommandSentAt;

  // ความเร็วใบพัด M1 + M2
  int propellerSpeed = 150;

  // ความเร็วสายพาน M3
  int beltSpeed = 150;

  // สถานะการทำงานเพื่อซิงก์กับ Failsafe 2000 ms ของ ESP32
  bool _propellerActive = false;
  bool _beltActive = false;

  // RGB animation
  late AnimationController _rgbController;

  @override
  void initState() {
    super.initState();

    _rgbController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();

    _startFailsafeSyncWatcher();
    checkBluetooth();
  }

  void _startFailsafeSyncWatcher() {
    _failsafeSyncTimer?.cancel();
    _failsafeSyncTimer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) {
        if (!mounted || !isConnected) return;
        if (!_propellerActive && !_beltActive) return;
        if (_lastCommandSentAt == null) return;

        final elapsedMs =
            DateTime.now().difference(_lastCommandSentAt!).inMilliseconds;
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
        } catch (_) {
          // ปล่อยให้ connectionState listener จัดการเมื่อหลุด
        }
      },
    );
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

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

  Future<void> scanForESP32() async {
    if (isScanning) return;

    final bluetoothState =
        await FlutterBluePlus.adapterState.first;

    if (bluetoothState != BluetoothAdapterState.on) {
      setState(() {
        statusText = "กรุณาเปิด Bluetooth ก่อน";
      });
      return;
    }

    setState(() {
      isScanning = true;
      scanResults.clear();
      statusText = "กำลังค้นหา ESP32...";
    });

    await scanSubscription?.cancel();

    scanSubscription =
        FlutterBluePlus.scanResults.listen((results) {
      if (!mounted) return;

      setState(() {
        scanResults = results;
      });
    });

    try {
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 5),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          statusText = "สแกนไม่สำเร็จ: $e";
        });
      }
    }

    if (mounted) {
      setState(() {
        isScanning = false;
      });
    }
  }

  Future<void> connectToESP32(BluetoothDevice device) async {
    try {
      setState(() {
        statusText = "กำลังเชื่อมต่อ...";
      });

      await FlutterBluePlus.stopScan();

      await device.connect(
        timeout: const Duration(seconds: 15),
      );

      esp32 = device;

      await connectionSubscription?.cancel();

      connectionSubscription =
          device.connectionState.listen((state) {
        if (!mounted) return;

        if (state == BluetoothConnectionState.connected) {
          setState(() {
            isConnected = true;
            _propellerActive = false;
            _beltActive = false;
            statusText = "เชื่อมต่อ ESP32 แล้ว";
          });
          _startHeartbeat();
        }

        if (state == BluetoothConnectionState.disconnected) {
          _stopHeartbeat();
          setState(() {
            isConnected = false;
            motorCharacteristic = null;
            _propellerActive = false;
            _beltActive = false;
            propellerSpeed = 0;
            beltSpeed = 0;
            statusText = "Bluetooth ถูกตัดการเชื่อมต่อ";
          });
        }
      });

      final services = await device.discoverServices();

      BluetoothCharacteristic? foundCharacteristic;

      for (final service in services) {
        if (service.uuid == serviceUuid) {
          for (final characteristic
              in service.characteristics) {
            if (characteristic.uuid == characteristicUuid) {
              foundCharacteristic = characteristic;
              break;
            }
          }
        }
      }

      if (foundCharacteristic == null) {
        _stopHeartbeat();
        setState(() {
          statusText = "ไม่พบ Motor Characteristic";
          isConnected = false;
        });

        await device.disconnect();
        return;
      }

      motorCharacteristic = foundCharacteristic;
      _lastCommandSentAt = DateTime.now();

      setState(() {
        isConnected = true;
        _propellerActive = false;
        _beltActive = false;
        statusText = "เชื่อมต่อ ESP32 สำเร็จ";
      });

      _startHeartbeat();
    } catch (e) {
      _stopHeartbeat();
      if (mounted) {
        setState(() {
          isConnected = false;
          motorCharacteristic = null;
          statusText = "เชื่อมต่อไม่สำเร็จ";
        });
      }

      debugPrint("CONNECT ERROR: $e");
    }
  }

  Future<void> sendCommand(String command) async {
    if (!isConnected || motorCharacteristic == null) {
      if (mounted) {
        setState(() {
          statusText = "ยังไม่ได้เชื่อมต่อ ESP32";
        });
      }
      return;
    }

    try {
      await motorCharacteristic!.write(
        command.codeUnits,
        withoutResponse: false,
      );

      _lastCommandSentAt = DateTime.now();

      if (!mounted) return;

      setState(() {
        if (command == "F" ||
            command == "B" ||
            command == "L" ||
            command == "R") {
          _propellerActive = propellerSpeed > 0;
        } else if (command == "S") {
          _propellerActive = false;
        } else if (command == "V") {
          _beltActive = beltSpeed > 0;
        } else if (command == "X") {
          _beltActive = false;
        }
        statusText = "ส่งคำสั่ง: $command";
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

    try {
      final command = "$type$clampedSpeed";

      await motorCharacteristic!.write(
        command.codeUnits,
        withoutResponse: false,
      );

      _lastCommandSentAt = DateTime.now();

      if (!mounted) return;

      setState(() {
        if (type == "P") {
          propellerSpeed = clampedSpeed;
          if (clampedSpeed == 0) {
            _propellerActive = false;
          }
        } else if (type == "T") {
          beltSpeed = clampedSpeed;
          if (clampedSpeed == 0) {
            _beltActive = false;
          }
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

  Future<void> disconnectESP32() async {
    _stopHeartbeat();

    try {
      await sendCommand("S");
      await sendCommand("X");
      await esp32?.disconnect();
    } catch (e) {
      debugPrint("DISCONNECT ERROR: $e");
    }

    if (mounted) {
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
  }
