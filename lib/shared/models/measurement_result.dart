class MeasurementResult {
  const MeasurementResult({
    required this.widthMeters,
    required this.heightMeters,
    required this.areaSquareMeters,
    required this.measuredAt,
    this.capturedImagePath,
    this.vinylDesignPath,
    this.notes,
  });

  final double widthMeters;
  final double heightMeters;
  final double areaSquareMeters;
  final DateTime measuredAt;
  final String? capturedImagePath;
  final String? vinylDesignPath;
  final String? notes;

  MeasurementResult copyWith({
    double? widthMeters,
    double? heightMeters,
    double? areaSquareMeters,
    DateTime? measuredAt,
    String? capturedImagePath,
    String? vinylDesignPath,
    String? notes,
  }) {
    return MeasurementResult(
      widthMeters: widthMeters ?? this.widthMeters,
      heightMeters: heightMeters ?? this.heightMeters,
      areaSquareMeters: areaSquareMeters ?? this.areaSquareMeters,
      measuredAt: measuredAt ?? this.measuredAt,
      capturedImagePath: capturedImagePath ?? this.capturedImagePath,
      vinylDesignPath: vinylDesignPath ?? this.vinylDesignPath,
      notes: notes ?? this.notes,
    );
  }
}
