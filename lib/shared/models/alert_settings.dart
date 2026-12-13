import 'sensitivity_profile.dart';

class AlertSettings {
  const AlertSettings({
    required this.profile,
    required this.jerkThresholdMs2,
    required this.fusionWindowMs,
    required this.graceSeconds,
    required this.fallbackThresholdMs2,
    required this.sirenEnabled,
    required this.flashlightEnabled,
    required this.vibrationEnabled,
    required this.darkPocketScreenEnabled,
    required this.pinCode,
    this.updatedAt,
  });

  final SensitivityProfile profile;
  final double jerkThresholdMs2;
  final int fusionWindowMs;
  final int graceSeconds;
  final double fallbackThresholdMs2;
  final bool sirenEnabled;
  final bool flashlightEnabled;
  final bool vibrationEnabled;
  final bool darkPocketScreenEnabled;
  final String pinCode;
  final DateTime? updatedAt;

  static const AlertSettings defaults = AlertSettings(
    profile: SensitivityProfile.crowdedTransit,
    jerkThresholdMs2: 12.0,
    fusionWindowMs: 1500,
    graceSeconds: 3,
    fallbackThresholdMs2: 18.0,
    sirenEnabled: true,
    flashlightEnabled: true,
    vibrationEnabled: true,
    darkPocketScreenEnabled: true,
    pinCode: '1234',
  );

  AlertSettings copyWith({
    SensitivityProfile? profile,
    double? jerkThresholdMs2,
    int? fusionWindowMs,
    int? graceSeconds,
    double? fallbackThresholdMs2,
    bool? sirenEnabled,
    bool? flashlightEnabled,
    bool? vibrationEnabled,
    bool? darkPocketScreenEnabled,
    String? pinCode,
    DateTime? updatedAt,
  }) {
    return AlertSettings(
      profile: profile ?? this.profile,
      jerkThresholdMs2: jerkThresholdMs2 ?? this.jerkThresholdMs2,
      fusionWindowMs: fusionWindowMs ?? this.fusionWindowMs,
      graceSeconds: graceSeconds ?? this.graceSeconds,
      fallbackThresholdMs2: fallbackThresholdMs2 ?? this.fallbackThresholdMs2,
      sirenEnabled: sirenEnabled ?? this.sirenEnabled,
      flashlightEnabled: flashlightEnabled ?? this.flashlightEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      darkPocketScreenEnabled:
          darkPocketScreenEnabled ?? this.darkPocketScreenEnabled,
      pinCode: pinCode ?? this.pinCode,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'id': 'default',
      'profile_code': profile.code,
      'jerk_threshold_ms2': jerkThresholdMs2,
      'fusion_window_ms': fusionWindowMs,
      'grace_seconds': graceSeconds,
      'fallback_threshold_ms2': fallbackThresholdMs2,
      'siren_enabled': sirenEnabled,
      'flashlight_enabled': flashlightEnabled,
      'vibration_enabled': vibrationEnabled,
      'dark_pocket_screen_enabled': darkPocketScreenEnabled,
      'pin_code': pinCode,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  factory AlertSettings.fromSupabaseJson(
    Map<String, dynamic> json, {
    List<SensitivityProfile> profiles = SensitivityProfile.defaults,
  }) {
    final code = json['profile_code'] as String? ?? 'crowded_transit';
    final matchedProfile = profiles.firstWhere(
      (item) => item.code == code,
      orElse: () => SensitivityProfile.byCode(code),
    );

    return AlertSettings(
      profile: matchedProfile,
      jerkThresholdMs2:
          (json['jerk_threshold_ms2'] as num?)?.toDouble() ??
          matchedProfile.jerkThresholdMs2,
      fusionWindowMs:
          (json['fusion_window_ms'] as num?)?.toInt() ??
          matchedProfile.fusionWindowMs,
      graceSeconds:
          (json['grace_seconds'] as num?)?.toInt() ??
          matchedProfile.graceSeconds,
      fallbackThresholdMs2:
          (json['fallback_threshold_ms2'] as num?)?.toDouble() ??
          matchedProfile.fallbackThresholdMs2,
      sirenEnabled: json['siren_enabled'] as bool? ?? true,
      flashlightEnabled: json['flashlight_enabled'] as bool? ?? true,
      vibrationEnabled: json['vibration_enabled'] as bool? ?? true,
      darkPocketScreenEnabled:
          json['dark_pocket_screen_enabled'] as bool? ?? true,
      pinCode: json['pin_code'] as String? ?? '1234',
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }
}
