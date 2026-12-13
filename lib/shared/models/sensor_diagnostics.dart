class SensorDiagnostics {
  const SensorDiagnostics({
    this.accelerometerAvailable = false,
    this.proximityAvailable = false,
    this.usingFallbackMode = false,
    this.flashlightAvailable = false,
    this.audioReady = false,
    this.currentAccelerationMs2 = 0.0,
    this.isProximityNear = false,
    this.lastErrorMessage,
    this.checkedAt,
  });

  final bool accelerometerAvailable;
  final bool proximityAvailable;
  final bool usingFallbackMode;
  final bool flashlightAvailable;
  final bool audioReady;
  final double currentAccelerationMs2;
  final bool isProximityNear;
  final String? lastErrorMessage;
  final DateTime? checkedAt;

  static const SensorDiagnostics initial = SensorDiagnostics();

  SensorDiagnostics copyWith({
    bool? accelerometerAvailable,
    bool? proximityAvailable,
    bool? usingFallbackMode,
    bool? flashlightAvailable,
    bool? audioReady,
    double? currentAccelerationMs2,
    bool? isProximityNear,
    String? lastErrorMessage,
    bool clearError = false,
    DateTime? checkedAt,
  }) {
    return SensorDiagnostics(
      accelerometerAvailable:
          accelerometerAvailable ?? this.accelerometerAvailable,
      proximityAvailable: proximityAvailable ?? this.proximityAvailable,
      usingFallbackMode: usingFallbackMode ?? this.usingFallbackMode,
      flashlightAvailable: flashlightAvailable ?? this.flashlightAvailable,
      audioReady: audioReady ?? this.audioReady,
      currentAccelerationMs2:
          currentAccelerationMs2 ?? this.currentAccelerationMs2,
      isProximityNear: isProximityNear ?? this.isProximityNear,
      lastErrorMessage:
          clearError ? null : (lastErrorMessage ?? this.lastErrorMessage),
      checkedAt: checkedAt ?? this.checkedAt,
    );
  }
}
