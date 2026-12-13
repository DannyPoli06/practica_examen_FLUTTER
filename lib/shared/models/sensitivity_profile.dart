class SensitivityProfile {
  const SensitivityProfile({
    required this.code,
    required this.name,
    required this.description,
    required this.jerkThresholdMs2,
    required this.fusionWindowMs,
    required this.graceSeconds,
    required this.fallbackThresholdMs2,
    this.sortOrder = 0,
  });

  final String code;
  final String name;
  final String description;
  final double jerkThresholdMs2;
  final int fusionWindowMs;
  final int graceSeconds;
  final double fallbackThresholdMs2;
  final int sortOrder;

  static const SensitivityProfile crowdedTransit = SensitivityProfile(
    code: 'crowded_transit',
    name: 'Transporte lleno',
    description: 'Mayor sensibilidad para buses o metro con aglomeración.',
    jerkThresholdMs2: 12.0,
    fusionWindowMs: 1500,
    graceSeconds: 3,
    fallbackThresholdMs2: 18.0,
    sortOrder: 1,
  );

  static const SensitivityProfile normalWalk = SensitivityProfile(
    code: 'normal_walk',
    name: 'Caminata normal',
    description: 'Balanceado para caminar sin falsas alarmas cotidianas.',
    jerkThresholdMs2: 15.5,
    fusionWindowMs: 1500,
    graceSeconds: 3,
    fallbackThresholdMs2: 21.0,
    sortOrder: 2,
  );

  static const SensitivityProfile backpack = SensitivityProfile(
    code: 'backpack',
    name: 'Mochila',
    description: 'Calibrado para compartimentos internos o bolsos cerrados.',
    jerkThresholdMs2: 13.5,
    fusionWindowMs: 1800,
    graceSeconds: 4,
    fallbackThresholdMs2: 19.5,
    sortOrder: 3,
  );

  static const SensitivityProfile custom = SensitivityProfile(
    code: 'custom',
    name: 'Personalizado',
    description: 'Umbrales definidos manualmente desde calibración.',
    jerkThresholdMs2: 14.0,
    fusionWindowMs: 1500,
    graceSeconds: 3,
    fallbackThresholdMs2: 20.0,
    sortOrder: 4,
  );

  static const List<SensitivityProfile> defaults = [
    crowdedTransit,
    normalWalk,
    backpack,
    custom,
  ];

  static SensitivityProfile byCode(String? code) {
    return defaults.firstWhere(
      (profile) => profile.code == code,
      orElse: () => crowdedTransit,
    );
  }

  SensitivityProfile copyWith({
    String? code,
    String? name,
    String? description,
    double? jerkThresholdMs2,
    int? fusionWindowMs,
    int? graceSeconds,
    double? fallbackThresholdMs2,
    int? sortOrder,
  }) {
    return SensitivityProfile(
      code: code ?? this.code,
      name: name ?? this.name,
      description: description ?? this.description,
      jerkThresholdMs2: jerkThresholdMs2 ?? this.jerkThresholdMs2,
      fusionWindowMs: fusionWindowMs ?? this.fusionWindowMs,
      graceSeconds: graceSeconds ?? this.graceSeconds,
      fallbackThresholdMs2: fallbackThresholdMs2 ?? this.fallbackThresholdMs2,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  factory SensitivityProfile.fromSupabaseJson(Map<String, dynamic> json) {
    return SensitivityProfile(
      code: json['code'] as String? ?? 'crowded_transit',
      name: json['name'] as String? ?? 'Transporte lleno',
      description: json['description'] as String? ?? '',
      jerkThresholdMs2: (json['jerk_threshold_ms2'] as num?)?.toDouble() ?? 12.0,
      fusionWindowMs: (json['fusion_window_ms'] as num?)?.toInt() ?? 1500,
      graceSeconds: (json['grace_seconds'] as num?)?.toInt() ?? 3,
      fallbackThresholdMs2:
          (json['fallback_threshold_ms2'] as num?)?.toDouble() ?? 18.0,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}
