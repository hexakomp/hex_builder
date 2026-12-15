/// Represents a dynamic metadata-driven record from FastAPI.
class DynamicRecord {
  final int id;
  final String entityCode;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DynamicRecord({
    required this.id,
    required this.entityCode,
    required this.data,
    required this.createdAt,
    required this.updatedAt,
  });

  DynamicRecord copyWith({
    int? id,
    String? entityCode,
    Map<String, dynamic>? data,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DynamicRecord(
      id: id ?? this.id,
      entityCode: entityCode ?? this.entityCode,
      data: data ?? this.data,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory DynamicRecord.fromJson(Map<String, dynamic> json) {
    return DynamicRecord(
      id: (json['id'] as num).toInt(),
      entityCode: json['entity_code']?.toString() ?? '',
      data: (json['data'] as Map?)?.cast<String, dynamic>() ?? {},
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

/// Paginated response wrapper matching hex_fastapi_core.PaginatedResponse.
class PaginatedRecords {
  final List<DynamicRecord> items;
  final int total;
  final int skip;
  final int limit;

  const PaginatedRecords({
    required this.items,
    required this.total,
    required this.skip,
    required this.limit,
  });

  factory PaginatedRecords.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List? ?? [];
    return PaginatedRecords(
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(DynamicRecord.fromJson)
          .toList(),
      total: (json['total'] as num?)?.toInt() ?? rawItems.length,
      skip: (json['skip'] as num?)?.toInt() ?? 0,
      limit: (json['limit'] as num?)?.toInt() ?? 50,
    );
  }
}
