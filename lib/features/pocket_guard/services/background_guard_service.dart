import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../shared/models/alert_settings.dart';
import '../../../shared/models/guard_status.dart';
import '../../../shared/models/security_incident.dart';

class BackgroundReadiness {
  const BackgroundReadiness({
    this.notificationsGranted = true,
    this.ignoringBatteryOptimizations = true,
  });

  final bool notificationsGranted;
  final bool ignoringBatteryOptimizations;

  bool get isFullyReady => notificationsGranted && ignoringBatteryOptimizations;
}

class BackgroundGuardSnapshot {
  const BackgroundGuardSnapshot({
    required this.status,
    required this.detectionMode,
    required this.armingSecondsRemaining,
    required this.graceSecondsRemaining,
    required this.currentAccelerationMs2,
    required this.peakAccelerationMs2,
    required this.accelerometerAvailable,
    required this.proximityAvailable,
    required this.usingFallbackMode,
    required this.isProximityNear,
    required this.flashlightAvailable,
    required this.audioReady,
    this.lastErrorMessage,
    this.statusNoticeMessage,
    this.pendingIncidents = const [],
  });

  final GuardStatus status;
  final DetectionMode detectionMode;
  final int armingSecondsRemaining;
  final int graceSecondsRemaining;
  final double currentAccelerationMs2;
  final double peakAccelerationMs2;
  final bool accelerometerAvailable;
  final bool proximityAvailable;
  final bool usingFallbackMode;
  final bool isProximityNear;
  final bool flashlightAvailable;
  final bool audioReady;
  final String? lastErrorMessage;
  final String? statusNoticeMessage;
  final List<SecurityIncident> pendingIncidents;

  factory BackgroundGuardSnapshot.fromMap(Map<dynamic, dynamic> map) {
    final rawIncidents = map['pendingIncidents'];
    final incidents = <SecurityIncident>[];
    if (rawIncidents is List) {
      for (final entry in rawIncidents) {
        if (entry is Map) {
          final occurredMs = (entry['occurredAtMs'] as num?)?.toInt();
          incidents.add(
            SecurityIncident(
              occurredAt: occurredMs != null
                  ? DateTime.fromMillisecondsSinceEpoch(occurredMs)
                  : DateTime.now(),
              peakAccelerationMs2:
                  (entry['peakAccelerationMs2'] as num?)?.toDouble() ?? 0.0,
              profileCode:
                  (entry['profileCode'] as String?) ?? 'crowded_transit',
              profileName: entry['profileName'] as String?,
              detectionMode: DetectionMode.fromCode(
                entry['detectionMode'] as String?,
              ),
              outcome: IncidentOutcome.fromCode(entry['outcome'] as String?),
              deviceLabel: entry['deviceLabel'] as String?,
              notes: entry['notes'] as String?,
            ),
          );
        }
      }
    }

    return BackgroundGuardSnapshot(
      status: GuardStatus.fromCode(map['status'] as String?),
      detectionMode: DetectionMode.fromCode(map['detectionMode'] as String?),
      armingSecondsRemaining:
          (map['armingSecondsRemaining'] as num?)?.toInt() ?? 0,
      graceSecondsRemaining:
          (map['graceSecondsRemaining'] as num?)?.toInt() ?? 0,
      currentAccelerationMs2:
          (map['currentAccelerationMs2'] as num?)?.toDouble() ?? 0.0,
      peakAccelerationMs2:
          (map['peakAccelerationMs2'] as num?)?.toDouble() ?? 0.0,
      accelerometerAvailable: (map['accelerometerAvailable'] as bool?) ?? false,
      proximityAvailable: (map['proximityAvailable'] as bool?) ?? false,
      usingFallbackMode: (map['usingFallbackMode'] as bool?) ?? false,
      isProximityNear: (map['isProximityNear'] as bool?) ?? false,
      flashlightAvailable: (map['flashlightAvailable'] as bool?) ?? false,
      audioReady: (map['audioReady'] as bool?) ?? true,
      lastErrorMessage: map['lastErrorMessage'] as String?,
      statusNoticeMessage: map['statusNoticeMessage'] as String?,
      pendingIncidents: incidents,
    );
  }
}

abstract class BackgroundGuardService {
  bool get isSupported;
  Stream<BackgroundGuardSnapshot> get events;
  Future<void> startArming(AlertSettings settings);
  Future<void> cancelArming();
  Future<void> updateSettings(AlertSettings settings);
  Future<void> triggerManualSos(AlertSettings settings);
  Future<void> disarm();
  Future<BackgroundGuardSnapshot?> getSnapshot();
  Future<void> clearPendingIncidents();
  Future<BackgroundReadiness> getReadiness();
  Future<bool> requestNotificationPermission();
  Future<bool> requestIgnoreBatteryOptimizations();
  void dispose();
}

class AndroidBackgroundGuardService implements BackgroundGuardService {
  AndroidBackgroundGuardService({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  }) : _methodChannel =
           methodChannel ??
           const MethodChannel('guardian_pocket/background_guard'),
       _eventChannel =
           eventChannel ??
           const EventChannel('guardian_pocket/background_events');

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;
  Stream<BackgroundGuardSnapshot>? _cachedStream;

  @override
  bool get isSupported => !kIsWeb && Platform.isAndroid;

  @override
  Stream<BackgroundGuardSnapshot> get events {
    if (!isSupported) {
      return const Stream<BackgroundGuardSnapshot>.empty();
    }
    _cachedStream ??= _eventChannel
        .receiveBroadcastStream()
        .where((dynamic event) => event is Map)
        .map(
          (dynamic event) =>
              BackgroundGuardSnapshot.fromMap(event as Map<dynamic, dynamic>),
        )
        .handleError((_) {});
    return _cachedStream!;
  }

  @override
  Future<void> startArming(AlertSettings settings) async {
    if (!isSupported) {
      return;
    }
    try {
      await _methodChannel.invokeMethod<void>(
        'startArming',
        _settingsPayload(settings),
      );
    } catch (_) {}
  }

  @override
  Future<void> cancelArming() async {
    if (!isSupported) {
      return;
    }
    try {
      await _methodChannel.invokeMethod<void>('cancelArming');
    } catch (_) {}
  }

  @override
  Future<void> updateSettings(AlertSettings settings) async {
    if (!isSupported) {
      return;
    }
    try {
      await _methodChannel.invokeMethod<void>(
        'updateSettings',
        _settingsPayload(settings),
      );
    } catch (_) {}
  }

  @override
  Future<void> triggerManualSos(AlertSettings settings) async {
    if (!isSupported) {
      return;
    }
    try {
      await _methodChannel.invokeMethod<void>(
        'triggerManualSos',
        _settingsPayload(settings),
      );
    } catch (_) {}
  }

  @override
  Future<void> disarm() async {
    if (!isSupported) {
      return;
    }
    try {
      await _methodChannel.invokeMethod<void>('disarm');
    } catch (_) {}
  }

  @override
  Future<BackgroundGuardSnapshot?> getSnapshot() async {
    if (!isSupported) {
      return null;
    }
    try {
      final raw = await _methodChannel.invokeMapMethod<dynamic, dynamic>(
        'getSnapshot',
      );
      if (raw == null) {
        return null;
      }
      return BackgroundGuardSnapshot.fromMap(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> clearPendingIncidents() async {
    if (!isSupported) {
      return;
    }
    try {
      await _methodChannel.invokeMethod<void>('clearPendingIncidents');
    } catch (_) {}
  }

  @override
  Future<BackgroundReadiness> getReadiness() async {
    if (!isSupported) {
      return const BackgroundReadiness();
    }
    try {
      final raw = await _methodChannel.invokeMapMethod<String, dynamic>(
        'getBackgroundReadiness',
      );
      if (raw == null) {
        return const BackgroundReadiness();
      }
      return BackgroundReadiness(
        notificationsGranted: (raw['notificationsGranted'] as bool?) ?? true,
        ignoringBatteryOptimizations:
            (raw['ignoringBatteryOptimizations'] as bool?) ?? true,
      );
    } catch (_) {
      return const BackgroundReadiness();
    }
  }

  @override
  Future<bool> requestNotificationPermission() async {
    if (!isSupported) {
      return true;
    }
    try {
      final granted = await _methodChannel.invokeMethod<bool>(
        'requestNotificationPermission',
      );
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestIgnoreBatteryOptimizations() async {
    if (!isSupported) {
      return true;
    }
    try {
      final ignoring = await _methodChannel.invokeMethod<bool>(
        'requestIgnoreBatteryOptimizations',
      );
      return ignoring ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {}

  Map<String, dynamic> _settingsPayload(AlertSettings settings) {
    return <String, dynamic>{
      'jerkThresholdMs2': settings.jerkThresholdMs2,
      'fusionWindowMs': settings.fusionWindowMs,
      'graceSeconds': settings.graceSeconds,
      'fallbackThresholdMs2': settings.fallbackThresholdMs2,
      'sirenEnabled': settings.sirenEnabled,
      'flashlightEnabled': settings.flashlightEnabled,
      'vibrationEnabled': settings.vibrationEnabled,
      'profileCode': settings.profile.code,
      'profileName': settings.profile.name,
    };
  }
}
