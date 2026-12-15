/// Contract for AI Chat response generation.
abstract class IChatRepository {
  Future<String> generateReply(String userMessage);
}

/// Local rule-based AI assistant response generator.
class LocalChatRepository implements IChatRepository {
  const LocalChatRepository();

  @override
  Future<String> generateReply(String userMessage) async {
    final lower = userMessage.toLowerCase();

    if (lower.contains('hello') || lower.contains('hi') || lower.contains('hey')) {
      return "Hello! How can I assist you right now?";
    } else if (lower.contains('help')) {
      return "I can answer your questions, summarize information, or help you navigate through the application.";
    } else if (lower.contains('entity') || lower.contains('entities')) {
      return "You can view, create, and manage your entities in the Entities section from the main navigation menu.";
    } else if (lower.contains('dashboard')) {
      return "The Dashboard provides a real-time view of all key metrics and recent activities.";
    }

    return "Thank you for your message! Is there anything specific you would like help with regarding the app?";
  }
}
