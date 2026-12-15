/// Field definition returned by GET /api/v1/views/{entity_code}/{view_type}.
class FieldSchema {
  final String key;
  final String label;
  final String fieldType;
  final List<String> options;
  final bool required;
  final int sortOrder;

  const FieldSchema({
    required this.key,
    required this.label,
    required this.fieldType,
    this.options = const [],
    this.required = false,
    this.sortOrder = 0,
  });

  factory FieldSchema.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options_json'];
    final optionsList = rawOptions is List
        ? rawOptions.map((e) => e.toString()).toList()
        : <String>[];

    return FieldSchema(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      fieldType: json['field_type']?.toString() ?? 'text',
      options: optionsList,
      required: json['required'] == true,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Navigation item representing an unlocked SysEntity.
class EntityNavItem {
  final String moduleCode;
  final String code;
  final String label;
  final String icon;

  const EntityNavItem({
    required this.moduleCode,
    required this.code,
    required this.label,
    required this.icon,
  });

  factory EntityNavItem.fromJson(Map<String, dynamic> json) {
    return EntityNavItem(
      moduleCode: json['module_code']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      icon: json['icon']?.toString() ?? 'table',
    );
  }
}

/// Unlocked module with its entities.
class ModuleSchema {
  final String moduleCode;
  final List<EntityNavItem> entities;

  const ModuleSchema({
    required this.moduleCode,
    required this.entities,
  });

  factory ModuleSchema.fromJson(Map<String, dynamic> json) {
    final rawEntities = json['entities'] as List? ?? [];
    return ModuleSchema(
      moduleCode: json['module_code']?.toString() ?? '',
      entities: rawEntities
          .whereType<Map<String, dynamic>>()
          .map(EntityNavItem.fromJson)
          .toList(),
    );
  }
}

/// Response for GET /api/v1/bootstrap.
class BootstrapData {
  final String companyId;
  final String companyName;
  final List<ModuleSchema> modules;
  final List<EntityNavItem> entities;

  const BootstrapData({
    required this.companyId,
    required this.companyName,
    required this.modules,
    required this.entities,
  });

  factory BootstrapData.empty() => const BootstrapData(
        companyId: 'demo-company',
        companyName: '',
        modules: [],
        entities: [],
      );

  bool isModuleActive(String moduleCode) =>
      modules.any((m) => m.moduleCode == moduleCode);

  factory BootstrapData.fromJson(Map<String, dynamic> json) {
    final rawModules = json['modules'] as List? ?? [];
    final rawEntities = json['entities'] as List? ?? [];
    return BootstrapData(
      companyId: json['company_id']?.toString() ?? 'demo-company',
      companyName: json['company_name']?.toString() ?? '',
      modules: rawModules
          .whereType<Map<String, dynamic>>()
          .map(ModuleSchema.fromJson)
          .toList(),
      entities: rawEntities
          .whereType<Map<String, dynamic>>()
          .map(EntityNavItem.fromJson)
          .toList(),
    );
  }
}

/// Response for GET /api/v1/views/{entity_code}/{view_type}.
class ViewConfig {
  final String entityCode;
  final String viewType;
  final Map<String, dynamic> configJson;
  final List<FieldSchema> fields;

  const ViewConfig({
    required this.entityCode,
    required this.viewType,
    required this.configJson,
    required this.fields,
  });

  factory ViewConfig.fromJson(Map<String, dynamic> json) {
    final rawFields = json['fields'] as List? ?? [];
    final fields = rawFields
        .whereType<Map<String, dynamic>>()
        .map(FieldSchema.fromJson)
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return ViewConfig(
      entityCode: json['entity_code']?.toString() ?? '',
      viewType: json['view_type']?.toString() ?? '',
      configJson: (json['config_json'] as Map?)?.cast<String, dynamic>() ?? {},
      fields: fields,
    );
  }
}
