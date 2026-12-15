import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hex_erp/core/config/api_endpoints.dart';
import 'package:hex_erp/core/di/core_providers.dart';
import 'package:hex_erp/core/network/api_client.dart';
import 'package:hex_erp/core/network/api_exception.dart';

/// Structured response from POST /api/v1/ai/assist.
class AiAssistResponse {
  final String action; // chat_reply | open_and_fill | patch_form | module_locked
  final String reply;
  final String? targetEntity;
  final Map<String, dynamic> patchData;

  const AiAssistResponse({
    required this.action,
    required this.reply,
    this.targetEntity,
    this.patchData = const {},
  });

  factory AiAssistResponse.fromJson(Map<String, dynamic> json) {
    return AiAssistResponse(
      action: json['action']?.toString() ?? 'chat_reply',
      reply: json['reply']?.toString() ?? json['message']?.toString() ?? '',
      targetEntity: json['target_entity']?.toString(),
      patchData: (json['patch_data'] as Map?)?.cast<String, dynamic>() ?? {},
    );
  }
}

/// Service calling FastAPI POST /api/v1/ai/assist.
class AiAssistService {
  final ApiClient _apiClient;

  AiAssistService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Future<AiAssistResponse> assist({
    required String text,
    String? activeEntity,
    Map<String, dynamic> currentData = const {},
  }) async {
    final response = await _apiClient.post(
      ApiEndpoints.aiAssist,
      body: {
        'text': text.trim(),
        'active_entity': activeEntity,
        'current_data': currentData,
      },
    );

    if (response is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Unexpected response format from AI assist endpoint.',
      );
    }
    return AiAssistResponse.fromJson(response);
  }
}

final aiAssistServiceProvider = Provider<AiAssistService>((ref) {
  return AiAssistService(apiClient: ref.watch(apiClientProvider));
});
