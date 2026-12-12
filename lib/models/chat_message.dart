enum ChatMessageRole { user, bot }

class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.role,
    required this.sentAt,
    this.isError = false,
  });

  final String text;
  final ChatMessageRole role;
  final DateTime sentAt;
  final bool isError;
}
