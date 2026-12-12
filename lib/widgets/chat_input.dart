import 'package:flutter/material.dart';

class ChatInput extends StatelessWidget {
  const ChatInput({
    super.key,
    required this.controller,
    required this.enabled,
    required this.quickChatOpen,
    required this.onChanged,
    required this.onQuickChat,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool quickChatOpen;
  final ValueChanged<String> onChanged;
  final VoidCallback onQuickChat;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final canSend = enabled && controller.text.trim().isNotEmpty;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE3E9E5)),
                ),
                child: TextField(
                  controller: controller,
                  enabled: enabled,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onChanged: onChanged,
                  onSubmitted: (_) => canSend ? onSend() : null,
                  decoration: const InputDecoration(
                    hintText: 'Message Abot...',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 40,
                  child: IconButton(
                    tooltip: quickChatOpen ? 'Close quick chat' : 'Quick chat',
                    onPressed: enabled ? onQuickChat : null,
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFE7F3EE),
                      foregroundColor: const Color(0xFF167C68),
                    ),
                    icon: Icon(
                      quickChatOpen ? Icons.close_rounded : Icons.add_rounded,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox.square(
                  dimension: 48,
                  child: IconButton.filled(
                    tooltip: 'Send message',
                    onPressed: canSend ? onSend : null,
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF167C68),
                      disabledBackgroundColor: const Color(0xFFE2E9E5),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.arrow_upward_rounded),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
