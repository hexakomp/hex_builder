/// Centralized API endpoint constants matching the FastAPI backend (/api/v1).
class ApiEndpoints {
  ApiEndpoints._();

  static const String baseUrl = 'http://localhost:8000/api/v1';

  // Auth & User endpoints
  static const String login = '/auth/login';
  static const String loginPin = '/auth/login/pin';
  static const String register = '/auth/signup';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String profile = '/users/me';

  // Metadata & Bootstrap endpoints
  static const String bootstrap = '/bootstrap';
  static String viewConfig(String entityCode, String viewType) =>
      '/views/$entityCode/$viewType';

  // Dynamic Entity CRUD endpoints
  static String queryRecords(String entityCode) => '/data/$entityCode/query';
  static String createRecord(String entityCode) => '/data/$entityCode';
  static String getRecord(String entityCode, dynamic recordId) =>
      '/data/$entityCode/$recordId';
  static String patchRecord(String entityCode, dynamic recordId) =>
      '/data/$entityCode/$recordId';
  static String deleteRecord(String entityCode, dynamic recordId) =>
      '/data/$entityCode/$recordId';

  // AI Coworker & Text-to-Form Assist endpoint
  static const String aiAssist = '/ai/assist';

  // Hexadmin Master Control Plane endpoints
  static const String masterLogin = '/master/auth/login';
  static const String masterCompanies = '/master/companies';
  static String masterCompanyContext(String companyId) =>
      '/master/companies/$companyId/context';
  static const String masterAiInstruction = '/master/ai-instruction';
  static String masterModuleStatus(String companyId, String moduleCode) =>
      '/master/companies/$companyId/modules/$moduleCode';
  static String masterCreateEntity(String companyId) =>
      '/master/companies/$companyId/entities';
  static String masterAddEntityField(String companyId, String entityCode) =>
      '/master/companies/$companyId/entities/$entityCode/fields';
}
