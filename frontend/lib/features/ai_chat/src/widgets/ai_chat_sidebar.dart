import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hex_erp/features/auth/auth.dart';
import '../ai_chat_provider.dart';
import 'ai_message_bubble.dart';

/// Clean & Simple Right Sidebar Chatbot Widget
class AiChatSidebar extends ConsumerStatefulWidget {
  final bool isDrawer;

  const AiChatSidebar({
    super.key,
    this.isDrawer = false,
  });

  @override
  ConsumerState<AiChatSidebar> createState() => _AiChatSidebarState();
}

class _AiChatSidebarState extends ConsumerState<AiChatSidebar> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSend() async {
    final text = _textController.text;
    if (text.trim().isEmpty) return;

    _textController.clear();
    _scrollToBottom();

    final response =
        await ref.read(aiChatMessagesProvider.notifier).sendMessage(text);
    _scrollToBottom();

    if (!mounted || response == null) return;

    if (response.action == 'open_and_fill' &&
        response.targetEntity != null &&
        response.targetEntity!.isNotEmpty) {
      context.go(
        '/app/${response.targetEntity}/new',
        extra: response.patchData,
      );
    } else if (response.action == 'module_locked' && response.reply.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response.reply)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(aiChatMessagesProvider);

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0F172A),
        border: Border(
          left: BorderSide(color: Color(0xFF1E293B), width: 1),
        ),
      ),
      child: Column(
        children: [
          // 1. Simple Header Bar
          _buildHeader(context),

          const Divider(height: 1, color: Color(0xFF1E293B)),

          // 2. Message List or Centered Welcome State
          Expanded(
            child: messages.isEmpty
                ? _buildEmptyState(context)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(14),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      return AiMessageBubble(message: messages[index]);
                    },
                  ),
          ),

          const Divider(height: 1, color: Color(0xFF1E293B)),

          // 3. Simple Input Composer
          _buildInputComposer(),
        ],
      ),
    );
  }

  /// Centered Welcome State shown before any messages are sent
  Widget _buildEmptyState(BuildContext context) {
    final userName = ref.watch(authProvider).currentUser?.name.trim() ?? '';
    final greeting = userName.isNotEmpty
        ? "Good to see you, $userName.\nWhat's Next"
        : "Good to see you.\nWhat's Next";

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: 0.5,
              child: Icon(
                Icons.hexagon_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              greeting,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Clean & Minimal Header Bar
  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      color: const Color(0xFF0F172A),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: Icon(
                Icons.chat_bubble_outline,
                size: 16,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'AI Chat',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const Spacer(),

          // Clear Chat Button
          IconButton(
            icon: const Icon(Icons.delete_outline,
                size: 18, color: Color(0xFF94A3B8)),
            tooltip: 'Clear Chat',
            onPressed: () {
              ref.read(aiChatMessagesProvider.notifier).clearHistory();
            },
          ),

          // Close Button
          IconButton(
            icon: const Icon(Icons.close, size: 18, color: Color(0xFF94A3B8)),
            tooltip: 'Close Chat',
            onPressed: () {
              if (widget.isDrawer) {
                Navigator.of(context).pop();
              } else {
                ref.read(chatSidebarOpenProvider.notifier).state = false;
              }
            },
          ),
        ],
      ),
    );
  }

  /// Simple Input Composer Field & Send Button
  Widget _buildInputComposer() {
    return Container(
      padding: const EdgeInsets.all(12),
      color: const Color(0xFF0B1120),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: TextField(
                controller: _textController,
                focusNode: _focusNode,
                minLines: 1,
                maxLines: 3,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: Colors.white,
                ),
                onSubmitted: (_) => _handleSend(),
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  hintStyle: GoogleFonts.inter(
                    fontSize: 13,
                    color: const Color(0xFF64748B),
                  ),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: _handleSend,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Color(0xFF2563EB),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.send_rounded,
                size: 16,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
