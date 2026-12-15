import 'entity_status.dart';

/// Domain entity model representing CRUD items.
class EntityModel {
  final String id;
  final String title;
  final String? description;
  final String? category;
  final EntityStatus entityStatus;
  final String? filePath;
  final DateTime createdAt;

  const EntityModel({
    required this.id,
    required this.title,
    this.description,
    this.category,
    this.entityStatus = EntityStatus.active,
    this.filePath,
    required this.createdAt,
  });

  /// Convenience getter returning the raw string label stored in SQLite.
  String get status => entityStatus.label;

  factory EntityModel.fromJson(Map<String, dynamic> json) {
    return EntityModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      category: json['category']?.toString(),
      entityStatus: EntityStatus.fromString(json['status']?.toString() ?? 'Active'),
      filePath: json['file_path']?.toString(),
      createdAt: json['created_at'] != null
          ? (DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  /// Delegates to [fromJson] — SQLite maps and JSON maps have identical structure.
  factory EntityModel.fromMap(Map<String, dynamic> map) => EntityModel.fromJson(map);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'status': entityStatus.label,
      'file_path': filePath,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toMap() => toJson();

  EntityModel copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    EntityStatus? entityStatus,
    String? filePath,
    DateTime? createdAt,
  }) {
    return EntityModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      entityStatus: entityStatus ?? this.entityStatus,
      filePath: filePath ?? this.filePath,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
