import 'dart:math' as math;
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/chat_message.dart';
import '../services/chat_api.dart';
import '../widgets/chat_input.dart';
import '../widgets/message_bubble.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, this.api, this.quickQuestions});

  final ChatApi? api;
  final List<String>? quickQuestions;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const _suggestions = ['Halo!', 'Apa kabar?', 'Kamu bisa apa?'];

  late final ChatApi _api;
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _messages = <ChatMessage>[];
  late final Future<List<String>> _quickQuestions;
  bool _isLoading = false;
  bool _isQuickChatOpen = false;
  bool? _isOnline;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ChatApi();
    final quickQuestions = widget.quickQuestions;
    _quickQuestions = quickQuestions == null
        ? _loadQuickQuestions()
        : Future.value(quickQuestions);
  }

  Future<List<String>> _loadQuickQuestions() async {
    final json = await rootBundle.loadString('api/data.json');
    final entries = jsonDecode(json);
    if (entries is! List) {
      throw const FormatException('Expected a list of question entries.');
    }

    return entries
        .whereType<Map<String, dynamic>>()
        .map((entry) => entry['input'])
        .whereType<String>()
        .where((question) => question.trim().isNotEmpty)
        .toList(growable: false);
  }

  @override
  void dispose() {
    _api.close();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage([String? suggestion]) async {
    if (_isLoading) return;
    final text = (suggestion ?? _controller.text).trim();
    if (text.isEmpty) return;

    _controller.clear();
    setState(() {
      _isQuickChatOpen = false;
      _isLoading = true;
      _messages.add(
        ChatMessage(
          text: text,
          role: ChatMessageRole.user,
          sentAt: DateTime.now(),
        ),
      );
    });
    _scrollToLatest();

    try {
      final answer = await _api.sendMessage(text);
      if (!mounted) return;
      setState(() {
        _isOnline = true;
        _messages.add(
          ChatMessage(
            text: answer,
            role: ChatMessageRole.bot,
            sentAt: DateTime.now(),
          ),
        );
      });
    } on ChatApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isOnline = false;
        _messages.add(
          ChatMessage(
            text: error.message,
            role: ChatMessageRole.bot,
            sentAt: DateTime.now(),
            isError: true,
          ),
        );
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        _scrollToLatest();
      }
    }
  }

  void _toggleQuickChat() {
    if (_isLoading) return;
    setState(() => _isQuickChatOpen = !_isQuickChatOpen);
  }

  Widget _buildQuickChatBubbles(double width) {
    return FutureBuilder<List<String>>(
      future: _quickQuestions,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Align(
            alignment: Alignment.centerRight,
            child: Text('Could not load quick questions.'),
          );
        }
        if (!snapshot.hasData) {
          return const Align(
            alignment: Alignment.centerRight,
            child: CircularProgressIndicator(),
          );
        }

        final questions = snapshot.data!;
        return ListView.separated(
          key: const ValueKey('quick-chat-list'),
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          itemCount: questions.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final question = questions[index];
            final bubbleRadius = BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: const Radius.circular(18),
              bottomRight: Radius.circular(index.isEven ? 5 : 18),
            );

            return Align(
              alignment: Alignment.centerRight,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width * 0.92),
                child: Material(
                  color: index.isEven
                      ? const Color(0xFFE7F3EE)
                      : const Color(0xFFF0F5F1),
                  borderRadius: bubbleRadius,
                  child: InkWell(
                    borderRadius: bubbleRadius,
                    onTap: () => _sendMessage(question),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 11,
                      ),
                      child: Text(
                        question,
                        style: const TextStyle(
                          color: Color(0xFF26332F),
                          fontSize: 14,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = switch (_isOnline) {
      true => 'Online',
      false => 'Offline',
      null => 'Not connected',
    };
    final statusColor = switch (_isOnline) {
      true => const Color(0xFF16856F),
      false => const Color(0xFF89938F),
      null => const Color(0xFFB2B9B5),
    };

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFE7F3EE),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.smart_toy_outlined,
                color: Color(0xFF167C68),
                size: 23,
              ),
            ),
            const SizedBox(width: 11),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Abot Chat',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      status,
                      style: const TextStyle(
                        color: Color(0xFF78837E),
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final panelWidth = math
              .min(320.0, math.max(0.0, constraints.maxWidth - 32))
              .toDouble();
          final panelHeight = math
              .min(252.0, constraints.maxHeight * 0.4)
              .toDouble();

          return Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child: ListView(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                      children: [
                        if (_messages.isEmpty) _buildWelcome(),
                        for (final message in _messages)
                          MessageBubble(message: message),
                        if (_isLoading) const _TypingIndicator(),
                      ],
                    ),
                  ),
                  ChatInput(
                    controller: _controller,
                    enabled: !_isLoading,
                    quickChatOpen: _isQuickChatOpen,
                    onChanged: (_) => setState(() {}),
                    onQuickChat: _toggleQuickChat,
                    onSend: _sendMessage,
                  ),
                ],
              ),
              if (_isQuickChatOpen && panelWidth > 0 && panelHeight > 0)
                Positioned(
                  right: 16,
                  bottom: 120,
                  width: panelWidth,
                  height: panelHeight,
                  child: _buildQuickChatBubbles(panelWidth),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildWelcome() {
    return Padding(
      padding: const EdgeInsets.only(top: 54),
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: const Color(0xFFE7F3EE),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Icon(
              Icons.smart_toy_rounded,
              size: 43,
              color: Color(0xFF167C68),
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            "Hello! I'm Abot.",
            style: TextStyle(
              color: Color(0xFF26332F),
              fontSize: 23,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'How can I help you today?',
            style: TextStyle(color: Color(0xFF7D8983), fontSize: 15),
          ),
          const SizedBox(height: 34),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'TRY ASKING',
              style: TextStyle(
                color: Color(0xFF89938F),
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 11),
          for (final suggestion in _suggestions)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: ActionChip(
                  onPressed: _isLoading ? null : () => _sendMessage(suggestion),
                  avatar: const Icon(
                    Icons.arrow_outward_rounded,
                    size: 16,
                    color: Color(0xFF167C68),
                  ),
                  label: Text(suggestion),
                  side: const BorderSide(color: Color(0xFFE5EAE6)),
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  labelStyle: const TextStyle(
                    color: Color(0xFF394640),
                    fontSize: 13,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE9EDE9)),
        ),
        child: const SizedBox(
          width: 28,
          height: 18,
          child: Center(
            child: SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFF167C68),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
