import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:proximity_sensor/proximity_sensor.dart';
import 'package:sensors_plus/sensors_plus.dart';

class EmaHighPassFilter {
  EmaHighPassFilter({this.alpha = 0.8});

  final double alpha;
  bool _initialized = false;
  double _gx = 0.0;
  double _gy = 0.0;
  double _gz = 0.0;

  double filter(double x, double y, double z) {
    if (!_initialized) {
      _gx = x;
      _gy = y;
      _gz = z;
      _initialized = true;
      return 0.0;
    }

    final beta = 1.0 - alpha;
    _gx = alpha * _gx + beta * x;
    _gy = alpha * _gy + beta * y;
    _gz = alpha * _gz + beta * z;

    final ax = x - _gx;
    final ay = y - _gy;
    final az = z - _gz;
    return math.sqrt(ax * ax + ay * ay + az * az);
  }

  void reset() {
    _initialized = false;
    _gx = 0.0;
    _gy = 0.0;
    _gz = 0.0;
  }
}

class SensorReading {
  const SensorReading({
    required this.netAccelerationMs2,
    required this.isProximityNear,
    required this.accelerometerAvailable,
    required this.proximityAvailable,
    required this.usingFallbackMode,
    required this.timestamp,
    this.lastErrorMessage,
  });

  factory SensorReading.initial() {
    return SensorReading(
      netAccelerationMs2: 0.0,
      isProximityNear: false,
      accelerometerAvailable: false,
      proximityAvailable: false,
      usingFallbackMode: false,
      timestamp: DateTime.now(),
    );
  }

  final double netAccelerationMs2;
  final bool isProximityNear;
  final bool accelerometerAvailable;
  final bool proximityAvailable;
  final bool usingFallbackMode;
  final String? lastErrorMessage;
  final DateTime timestamp;

  SensorReading copyWith({
    double? netAccelerationMs2,
    bool? isProximityNear,
    bool? accelerometerAvailable,
    bool? proximityAvailable,
    bool? usingFallbackMode,
    String? lastErrorMessage,
    bool clearError = false,
    DateTime? timestamp,
  }) {
    return SensorReading(
      netAccelerationMs2: netAccelerationMs2 ?? this.netAccelerationMs2,
      isProximityNear: isProximityNear ?? this.isProximityNear,
      accelerometerAvailable:
          accelerometerAvailable ?? this.accelerometerAvailable,
      proximityAvailable: proximityAvailable ?? this.proximityAvailable,
      usingFallbackMode: usingFallbackMode ?? this.usingFallbackMode,
      lastErrorMessage:
          clearError ? null : (lastErrorMessage ?? this.lastErrorMessage),
      timestamp: timestamp ?? this.timestamp,
    );
  }
}

abstract class SensorFusionService {
  Stream<SensorReading> get readings;
  SensorReading get latestReading;
  Future<void> start();
  Future<void> stop();
  Future<String> getDeviceLabel();
  void dispose();
}

class DeviceSensorFusionService implements SensorFusionService {
  DeviceSensorFusionService({
    Stream<AccelerometerEvent>? accelerometerStream,
    Stream<int>? proximityStream,
    this.fallbackTimeout = const Duration(seconds: 2),
    MethodChannel? deviceChannel,
    EventChannel? nativeProximityChannel,
  }) : _customAccelerometerStream = accelerometerStream,
       _customProximityStream = proximityStream,
       _deviceChannel =
           deviceChannel ?? const MethodChannel('guardian_pocket/device'),
       _nativeProximityChannel =
           nativeProximityChannel ??
           const EventChannel('guardian_pocket/proximity');

  final Stream<AccelerometerEvent>? _customAccelerometerStream;
  final Stream<int>? _customProximityStream;
  final Duration fallbackTimeout;
  final MethodChannel _deviceChannel;
  final EventChannel _nativeProximityChannel;

  final EmaHighPassFilter _emaFilter = EmaHighPassFilter();
  final StreamController<SensorReading> _controller =
      StreamController<SensorReading>.broadcast();

  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<int>? _proximitySub;
  Timer? _proximityFallbackTimer;
  SensorReading _latest = SensorReading.initial();
  bool _started = false;
  bool _disposed = false;
  bool _triedNativeProximity = false;

  @override
  Stream<SensorReading> get readings => _controller.stream;

  @override
  SensorReading get latestReading => _latest;

  @override
  Future<void> start() async {
    if (_started || _disposed) {
      return;
    }
    _started = true;
    _triedNativeProximity = false;
    _emaFilter.reset();

    _startAccelerometer();
    _startProximity();
  }

  @override
  Future<void> stop() async {
    _started = false;
    _proximityFallbackTimer?.cancel();
    _proximityFallbackTimer = null;
    await _accelSub?.cancel();
    _accelSub = null;
    await _proximitySub?.cancel();
    _proximitySub = null;
  }

  @override
  Future<String> getDeviceLabel() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return 'Dispositivo Android';
    }
    try {
      final label = await _deviceChannel.invokeMethod<String>('getDeviceLabel');
      if (label != null && label.trim().isNotEmpty) {
        return label.trim();
      }
    } catch (_) {}
    return 'Dispositivo Android';
  }

  @override
  void dispose() {
    _disposed = true;
    _proximityFallbackTimer?.cancel();
    _accelSub?.cancel();
    _proximitySub?.cancel();
    _controller.close();
  }

  void _startAccelerometer() {
    try {
      final stream =
          _customAccelerometerStream ??
          accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval);
      _accelSub = stream.listen(
        (event) {
          final net = _emaFilter.filter(event.x, event.y, event.z);
          _emit(
            _latest.copyWith(
              netAccelerationMs2: net,
              accelerometerAvailable: true,
              timestamp: DateTime.now(),
            ),
          );
        },
        onError: (Object error) {
          _emit(
            _latest.copyWith(
              accelerometerAvailable: false,
              lastErrorMessage:
                  'Error en el sensor de acelerómetro: ${error.toString()}',
              timestamp: DateTime.now(),
            ),
          );
        },
      );
    } catch (error) {
      _emit(
        _latest.copyWith(
          accelerometerAvailable: false,
          lastErrorMessage:
              'Acelerómetro no disponible en este dispositivo: $error',
          timestamp: DateTime.now(),
        ),
      );
    }
  }

  void _startProximity() {
    _scheduleProximityFallback();

    if (_customProximityStream != null) {
      _listenToProximityStream(_customProximityStream, allowNativeBackup: false);
      return;
    }

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      _activateProximityFallback(
        'Sensor de proximidad no disponible en esta plataforma; modo solo acelerómetro activo.',
      );
      return;
    }

    try {
      _listenToProximityStream(ProximitySensor.events, allowNativeBackup: true);
    } catch (_) {
      _tryNativeProximityChannel();
    }
  }

  void _listenToProximityStream(
    Stream<int> stream, {
    required bool allowNativeBackup,
  }) {
    _proximitySub?.cancel();
    _proximitySub = stream.listen(
      (value) {
        _proximityFallbackTimer?.cancel();
        final isNear = value > 0;
        _emit(
          _latest.copyWith(
            isProximityNear: isNear,
            proximityAvailable: true,
            usingFallbackMode: false,
            clearError: _latest.usingFallbackMode,
            timestamp: DateTime.now(),
          ),
        );
      },
      onError: (_) {
        if (allowNativeBackup && !_triedNativeProximity) {
          _tryNativeProximityChannel();
        } else {
          _activateProximityFallback(
            'Sensor de proximidad sin respuesta; modo solo acelerómetro activo.',
          );
        }
      },
    );
  }

  void _tryNativeProximityChannel() {
    if (_triedNativeProximity || _disposed) {
      return;
    }
    _triedNativeProximity = true;
    try {
      final nativeStream = _nativeProximityChannel
          .receiveBroadcastStream()
          .map((dynamic event) => (event as num?)?.toInt() ?? 0);
      _listenToProximityStream(nativeStream, allowNativeBackup: false);
    } catch (_) {
      _activateProximityFallback(
        'Sensor de proximidad no disponible; modo solo acelerómetro activo.',
      );
    }
  }

  void _scheduleProximityFallback() {
    _proximityFallbackTimer?.cancel();
    _proximityFallbackTimer = Timer(fallbackTimeout, () {
      if (_disposed || _latest.proximityAvailable) {
        return;
      }
      if (!_triedNativeProximity && _customProximityStream == null) {
        _tryNativeProximityChannel();
        _proximityFallbackTimer = Timer(const Duration(milliseconds: 800), () {
          if (_disposed || _latest.proximityAvailable) {
            return;
          }
          _activateProximityFallback(
            'Sensor de proximidad sin respuesta; modo solo acelerómetro activo.',
          );
        });
        return;
      }
      _activateProximityFallback(
        'Sensor de proximidad sin respuesta; modo solo acelerómetro activo.',
      );
    });
  }

  void _activateProximityFallback(String reason) {
    if (_disposed) {
      return;
    }
    _emit(
      _latest.copyWith(
        proximityAvailable: false,
        usingFallbackMode: true,
        isProximityNear: false,
        lastErrorMessage: reason,
        timestamp: DateTime.now(),
      ),
    );
  }

  void _emit(SensorReading reading) {
    _latest = reading;
    if (!_disposed && !_controller.isClosed) {
      _controller.add(reading);
    }
  }
}
