/// Models for Hexadmin Master Control Plane.
class MasterCompanyModule {
  final String moduleCode;
  final bool isActive;

  const MasterCompanyModule({
    required this.moduleCode,
    required this.isActive,
  });

  factory MasterCompanyModule.fromJson(Map<String, dynamic> json) {
    return MasterCompanyModule(
      moduleCode: json['module_code']?.toString() ?? '',
      isActive: json['is_active'] == true,
    );
  }
}

class MasterCompany {
  final String id;
  final String name;
  final String subdomain;
  final String dbUrl;
  final String? companyContext;
  final List<MasterCompanyModule> modules;

  const MasterCompany({
    required this.id,
    required this.name,
    required this.subdomain,
    required this.dbUrl,
    this.companyContext,
    this.modules = const [],
  });

  factory MasterCompany.fromJson(Map<String, dynamic> json) {
    final rawMods = json['modules'] as List? ?? [];
    return MasterCompany(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      subdomain: json['subdomain']?.toString() ?? '',
      dbUrl: json['db_url']?.toString() ?? '',
      companyContext: json['company_context']?.toString(),
      modules: rawMods
          .whereType<Map<String, dynamic>>()
          .map(MasterCompanyModule.fromJson)
          .toList(),
    );
  }
}

class MasterFieldInput {
  final String key;
  final String label;
  final String fieldType;
  final List<String>? optionsJson;
  final bool required;
  final int sortOrder;

  const MasterFieldInput({
    required this.key,
    required this.label,
    required this.fieldType,
    this.optionsJson,
    this.required = false,
    this.sortOrder = 0,
  });

  Map<String, dynamic> toJson() => {
        'key': key,
        'label': label,
        'field_type': fieldType,
        if (optionsJson != null) 'options_json': optionsJson,
        'required': required,
        'sort_order': sortOrder,
      };
}

