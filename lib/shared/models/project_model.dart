import 'vinyl_material.dart';

enum ProjectStatus {
  quoted,
  inProgress,
  completed,
}

class ProjectModel {
  const ProjectModel({
    required this.id,
    required this.name,
    required this.clientName,
    required this.createdAt,
    required this.widthMeters,
    required this.heightMeters,
    required this.areaSquareMeters,
    required this.materialType,
    required this.rollWidthMeters,
    required this.wastePercentage,
    required this.estimatedTotalCost,
    required this.status,
    this.evidenceImageUrl,
    this.notes,
  });

  final String id;
  final String name;
  final String clientName;
  final DateTime createdAt;
  final double widthMeters;
  final double heightMeters;
  final double areaSquareMeters;
  final VinylMaterialType materialType;
  final double rollWidthMeters;
  final double wastePercentage;
  final double estimatedTotalCost;
  final ProjectStatus status;
  final String? evidenceImageUrl;
  final String? notes;
}
