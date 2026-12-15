import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'ai_assist_service.dart';
import 'chat_message.dart';

/// Holds the currently open form context for the right-hand AI Copilot panel.
class ActiveFormContext {
  final String? activeEntity;
  final Map<String, dynamic> currentData;
  final Map<String, dynamic> pendingPatch;
  final int patchVersion;

  const ActiveFormContext({
    this.activeEntity,
    this.currentData = const {},
    this.pendingPatch = const {},
    this.patchVersion = 0,
  });

  ActiveFormContext copyWith({
    String? activeEntity,
    bool clearActiveEntity = false,
    Map<String, dynamic>? currentData,
    Map<String, dynamic>? pendingPatch,
    int? patchVersion,
  }) {
    return ActiveFormContext(
      activeEntity: clearActiveEntity ? null : (activeEntity ?? this.activeEntity),
      currentData: currentData ?? this.currentData,
      pendingPatch: pendingPatch ?? this.pendingPatch,
      patchVersion: patchVersion ?? this.patchVersion,
    );
  }
}

class ActiveFormContextNotifier extends StateNotifier<ActiveFormContext> {
  ActiveFormContextNotifier() : super(const ActiveFormContext());

  void setActiveForm(String entityCode, Map<String, dynamic> data) {
    state = ActiveFormContext(
      activeEntity: entityCode,
      currentData: Map<String, dynamic>.from(data),
      pendingPatch: const {},
      patchVersion: state.patchVersion,
    );
  }

  void updateCurrentData(Map<String, dynamic> data) {
    if (state.activeEntity == null) return;
    state = state.copyWith(currentData: Map<String, dynamic>.from(data));
  }

  void applyPatch(Map<String, dynamic> patch) {
    if (patch.isEmpty) return;
    state = state.copyWith(
      currentData: {...state.currentData, ...patch},
      pendingPatch: Map<String, dynamic>.from(patch),
      patchVersion: state.patchVersion + 1,
    );
  }

  void clear() {
    state = const ActiveFormContext();
  }
}

final activeFormContextProvider =
    StateNotifierProvider<ActiveFormContextNotifier, ActiveFormContext>((ref) {
  return ActiveFormContextNotifier();
});

/// Provider controlling whether the AI Chat Right Sidebar is open or closed.
final chatSidebarOpenProvider = StateProvider<bool>((ref) => true);

/// Main AI Chat Messages Notifier wired to POST /api/v1/ai/assist.
final aiChatMessagesProvider =
    StateNotifierProvider<AiChatNotifier, List<ChatMessage>>((ref) {
  final aiAssistService = ref.watch(aiAssistServiceProvider);
  return AiChatNotifier(ref: ref, aiAssistService: aiAssistService);
});

class AiChatNotifier extends StateNotifier<List<ChatMessage>> {
  final Ref _ref;
  final AiAssistService _aiAssistService;

  AiChatNotifier({
    required Ref ref,
    required AiAssistService aiAssistService,
  })  : _ref = ref,
        _aiAssistService = aiAssistService,
        super([]);

  /// Sends a message to POST /api/v1/ai/assist and returns the structured response.
  Future<AiAssistResponse?> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;

    final userMessage = ChatMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      role: MessageRole.user,
      content: trimmed,
      timestamp: DateTime.now(),
    );

    state = [...state, userMessage];

    final tempThinkingId = 'thinking_${DateTime.now().millisecondsSinceEpoch}';
    final thinkingMessage = ChatMessage(
      id: tempThinkingId,
      role: MessageRole.assistant,
      content: 'Thinking...',
      timestamp: DateTime.now(),
      isThinking: true,
    );
    state = [...state, thinkingMessage];

    try {
      final formCtx = _ref.read(activeFormContextProvider);
      final response = await _aiAssistService.assist(
        text: trimmed,
        activeEntity: formCtx.activeEntity,
        currentData: formCtx.currentData,
      );

      if (response.action == 'patch_form' && response.patchData.isNotEmpty) {
        _ref.read(activeFormContextProvider.notifier).applyPatch(response.patchData);
      }

      final replyText = response.reply.isNotEmpty
          ? response.reply
          : 'Done.';

      final assistantMessage = ChatMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        role: MessageRole.assistant,
        content: replyText,
        timestamp: DateTime.now(),
        isThinking: false,
      );

      state = [
        for (final msg in state)
          if (msg.id == tempThinkingId) assistantMessage else msg,
      ];
      return response;
    } catch (e) {
      final errorMessage = ChatMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        role: MessageRole.assistant,
        content: 'Sorry, I encountered an error: $e',
        timestamp: DateTime.now(),
        isThinking: false,
      );

      state = [
        for (final msg in state)
          if (msg.id == tempThinkingId) errorMessage else msg,
      ];
      return null;
    }
  }

  void clearHistory() {
    state = [];
  }
}
