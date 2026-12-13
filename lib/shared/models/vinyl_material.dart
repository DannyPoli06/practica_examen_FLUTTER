enum VinylMaterialType {
  matte,
  glossy,
  microperforated,
  wallpaper,
}

class VinylMaterial {
  const VinylMaterial({
    required this.type,
    required this.name,
    required this.defaultPricePerSqMeter,
    required this.defaultRollWidthMeters,
  });

  final VinylMaterialType type;
  final String name;
  final double defaultPricePerSqMeter;
  final double defaultRollWidthMeters;

  static const List<VinylMaterial> catalog = [
    VinylMaterial(
      type: VinylMaterialType.matte,
      name: 'Vinilo mate',
      defaultPricePerSqMeter: 280.0,
      defaultRollWidthMeters: 1.52,
    ),
    VinylMaterial(
      type: VinylMaterialType.glossy,
      name: 'Vinilo brillante',
      defaultPricePerSqMeter: 310.0,
      defaultRollWidthMeters: 1.52,
    ),
    VinylMaterial(
      type: VinylMaterialType.microperforated,
      name: 'Vinilo microperforado',
      defaultPricePerSqMeter: 390.0,
      defaultRollWidthMeters: 1.37,
    ),
    VinylMaterial(
      type: VinylMaterialType.wallpaper,
      name: 'Papel tapiz',
      defaultPricePerSqMeter: 340.0,
      defaultRollWidthMeters: 1.06,
    ),
  ];
}
