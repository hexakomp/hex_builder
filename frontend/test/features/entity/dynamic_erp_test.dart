import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:hex_erp/core/network/api_client.dart';
import 'package:hex_erp/core/services/storage_service.dart';
import 'package:hex_erp/features/ai_chat/ai_chat.dart';
import 'package:hex_erp/features/entity/entity.dart';
import 'package:hex_erp/features/master/master.dart';
import 'package:hex_erp/features/metadata/metadata.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'auth_token': 'test-jwt',
      'master_auth_token': 'master-jwt',
    });
    final prefs = await SharedPreferences.getInstance();
    StorageService.withPrefs(prefs);
  });

  test('MetadataRepository fetches bootstrap and viewConfig with X-Company-ID',
      () async {
    final mockClient = MockClient((request) async {
      expect(request.headers['X-Company-ID'], equals('demo-company'));
      expect(request.headers['Authorization'], equals('Bearer test-jwt'));

      if (request.url.path.endsWith('/bootstrap')) {
        return http.Response(
          jsonEncode({
            'company_id': 'demo-company',
            'company_name': 'Demo Corporation',
            'modules': [
              {
                'module_code': 'accounting',
                'entities': [
                  {
                    'module_code': 'accounting',
                    'code': 'invoices',
                    'label': 'Invoices',
                    'icon': 'receipt',
                  }
                ],
              }
            ],
            'entities': [
              {
                'module_code': 'accounting',
                'code': 'invoices',
                'label': 'Invoices',
                'icon': 'receipt',
              }
            ],
          }),
          200,
        );
      }

      if (request.url.path.endsWith('/views/invoices/form')) {
        return http.Response(
          jsonEncode({
            'entity_code': 'invoices',
            'view_type': 'form',
            'config_json': {'submit_label': 'Save Invoice'},
            'fields': [
              {
                'key': 'amount',
                'label': 'Amount',
                'field_type': 'currency',
                'required': true,
                'sort_order': 2,
              },
              {
                'key': 'invoice_no',
                'label': 'Invoice #',
                'field_type': 'text',
                'required': true,
                'sort_order': 1,
              },
            ],
          }),
          200,
        );
      }

      return http.Response('Not found', 404);
    });

    final repo = MetadataRepository(
      apiClient: ApiClient(
        baseUrl: 'http://localhost:8000/api/v1',
        client: mockClient,
      ),
    );

    final bootstrap = await repo.fetchBootstrap();
    expect(bootstrap.companyId, equals('demo-company'));
    expect(bootstrap.isModuleActive('accounting'), isTrue);
    expect(bootstrap.entities.first.code, equals('invoices'));

    final view = await repo.fetchViewConfig('invoices', 'form');
    expect(view.entityCode, equals('invoices'));
    expect(view.fields.first.key, equals('invoice_no'));
    expect(view.fields.last.key, equals('amount'));
  });

  test('DynamicEntityRepository queries, creates, and patches records',
      () async {
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/data/tickets/query')) {
        return http.Response(
          jsonEncode({
            'items': [
              {
                'id': 1,
                'entity_code': 'tickets',
                'data': {'title': 'Fix bug', 'status': 'Open'},
                'created_at': '2026-12-15T10:00:00Z',
                'updated_at': '2026-12-15T10:00:00Z',
              }
            ],
            'total': 1,
            'skip': 0,
            'limit': 50,
          }),
          200,
        );
      }
      if (request.method == 'POST' && request.url.path.endsWith('/data/tickets')) {
        return http.Response(
          jsonEncode({
            'id': 2,
            'entity_code': 'tickets',
            'data': jsonDecode(request.body),
            'created_at': '2026-12-15T10:00:00Z',
            'updated_at': '2026-12-15T10:00:00Z',
          }),
          201,
        );
      }
      if (request.method == 'PATCH' &&
          request.url.path.endsWith('/data/tickets/1')) {
        return http.Response(
          jsonEncode({
            'id': 1,
            'entity_code': 'tickets',
            'data': {'title': 'Fix bug', 'status': 'Resolved'},
            'created_at': '2026-12-15T10:00:00Z',
            'updated_at': '2026-12-15T10:01:00Z',
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final repo = DynamicEntityRepository(
      apiClient: ApiClient(
        baseUrl: 'http://localhost:8000/api/v1',
        client: mockClient,
      ),
    );

    final queried = await repo.queryRecords('tickets', search: 'bug');
    expect(queried.items.length, equals(1));
    expect(queried.items.first.entityCode, equals('tickets'));
    expect(queried.items.first.data['status'], equals('Open'));

    final created = await repo.createRecord('tickets', {'title': 'New'});
    expect(created.id, equals(2));

    final patched =
        await repo.patchRecord('tickets', 1, {'status': 'Resolved'});
    expect(patched.data['status'], equals('Resolved'));
  });

  test('AiAssistService parses chat_reply, open_and_fill, and patch_form',
      () async {
    final mockClient = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final text = body['text']?.toString() ?? '';
      if (text.contains('currency')) {
        return http.Response(
          jsonEncode({
            'action': 'chat_reply',
            'reply': 'Default currency is INR.',
            'target_entity': null,
            'patch_data': <String, dynamic>{},
          }),
          200,
        );
      }
      if (body['active_entity'] == null) {
        return http.Response(
          jsonEncode({
            'action': 'open_and_fill',
            'reply': 'Opened new invoice for Acme Corp.',
            'target_entity': 'invoices',
            'patch_data': {'customer_name': 'Acme Corp', 'amount': 15000},
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'action': 'patch_form',
          'reply': 'Updated status to Paid.',
          'target_entity': 'invoices',
          'patch_data': {'status': 'Paid'},
        }),
        200,
      );
    });

    final service = AiAssistService(
      apiClient: ApiClient(
        baseUrl: 'http://localhost:8000/api/v1',
        client: mockClient,
      ),
    );

    final qaResp = await service.assist(text: 'What is our currency?');
    expect(qaResp.action, equals('chat_reply'));
    expect(qaResp.reply, equals('Default currency is INR.'));
    expect(qaResp.targetEntity, isNull);
    expect(qaResp.patchData, isEmpty);

    final dashResp = await service.assist(text: 'Create invoice for Acme');
    expect(dashResp.action, equals('open_and_fill'));
    expect(dashResp.targetEntity, equals('invoices'));
    expect(dashResp.patchData['amount'], equals(15000));
    expect(dashResp.reply, equals('Opened new invoice for Acme Corp.'));

    final formResp = await service.assist(
      text: 'Mark as Paid',
      activeEntity: 'invoices',
      currentData: {'customer_name': 'Acme Corp'},
    );
    expect(formResp.action, equals('patch_form'));
    expect(formResp.patchData, equals({'status': 'Paid'}));
    expect(formResp.reply, equals('Updated status to Paid.'));
  });

  test('MasterRepository fetches companies and toggles module with master JWT',
      () async {
    final mockClient = MockClient((request) async {
      expect(request.headers['Authorization'], equals('Bearer master-jwt'));
      if (request.url.path.endsWith('/master/companies')) {
        return http.Response(
          jsonEncode([
            {
              'id': 'demo-company',
              'name': 'Demo Corporation',
              'subdomain': 'demo',
              'db_url': 'sqlite+aiosqlite:///./data/companies/demo-company.db',
              'company_context': 'B2B software',
              'modules': [
                {'module_code': 'accounting', 'is_active': true},
                {'module_code': 'tickets', 'is_active': true},
              ],
            }
          ]),
          200,
        );
      }
      if (request.url.path.endsWith('/master/companies/demo-company/modules/tickets') &&
          request.method == 'PATCH') {
        return http.Response(
          jsonEncode({
            'company_id': 'demo-company',
            'module_code': 'tickets',
            'is_active': false,
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final repo = MasterRepository(
      apiClient: ApiClient(
        baseUrl: 'http://localhost:8000/api/v1',
        client: mockClient,
      ),
    );

    final companies = await repo.fetchCompanies();
    expect(companies.length, equals(1));
    expect(companies.first.id, equals('demo-company'));

    final isActive = await repo.setModuleStatus(
      'demo-company',
      'tickets',
      isActive: false,
    );
    expect(isActive, isFalse);
  });
}
