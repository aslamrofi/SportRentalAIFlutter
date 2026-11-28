import 'package:flutter/material.dart';

import '../models/sport_item.dart';
import '../services/open_ai_service.dart';
import '../theme/app_theme.dart';
import '../widgets/sport_dropdown.dart';

class _ChatMessage {
  const _ChatMessage({required this.sender, required this.text});

  final String sender;
  final String text;
}

/// Multi-turn AI Coach & Rules assistant (`AdviceFragment` parity).
class AdviceScreen extends StatefulWidget {
  const AdviceScreen({super.key, required this.openAiService});

  final OpenAiService openAiService;

  @override
  State<AdviceScreen> createState() => _AdviceScreenState();
}

class _AdviceScreenState extends State<AdviceScreen> {
  final TextEditingController _questionController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _selectedSport = kSportsList.first.name;
  final List<Map<String, String>> _apiHistory = [];
  final List<_ChatMessage> _messages = [];
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _resetChatHistory(
      'Welcome to **SportRental AI Coach**! Ask me anything about venue guidelines, court rules, safety precautions, or latest news in $_selectedSport.',
    );
  }

  @override
  void dispose() {
    _questionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _resetChatHistory(String welcomeMessage) {
    _apiHistory.clear();
    _messages.clear();

    _apiHistory.add({
      'role': 'system',
      'content':
          "You are SportRental AI's Sports Coach and Venue Advisor for $_selectedSport. Give concise, highly accurate, and friendly answers regarding court rules, safety precautions, warm-up tips, and sports news updates. Remember the context of our ongoing conversation. Use Markdown bolding for emphasis.",
    });

    _messages.add(_ChatMessage(sender: 'AI Coach', text: welcomeMessage));
  }

  Future<void> _sendQuestion() async {
    final question = _questionController.text.trim();
    if (question.isEmpty || _isSending) return;

    _questionController.clear();
    FocusScope.of(context).unfocus();

    final userMsg = {'role': 'user', 'content': question};
    setState(() {
      _messages.add(_ChatMessage(sender: 'You', text: question));
      _apiHistory.add(userMsg);
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final reply = await widget.openAiService.sendCoachChat(_apiHistory);
      if (!mounted) return;
      setState(() {
        _apiHistory.add({'role': 'assistant', 'content': reply});
        _messages.add(_ChatMessage(sender: 'AI Coach', text: reply));
        _isSending = false;
      });
    } on OpenAiException catch (e) {
      if (!mounted) return;
      setState(() {
        _apiHistory.remove(userMsg);
        _messages.add(_ChatMessage(sender: 'System Error', text: e.message));
        _isSending = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _apiHistory.remove(userMsg);
        _messages.add(
          _ChatMessage(sender: 'Error', text: 'Network error: $e'),
        );
        _isSending = false;
      });
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final topics = kSportsList.map((s) => s.name).toList();

    return Column(
      children: [
        // Topic selector bar
        Container(
          color: AppTheme.card,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              const Text(
                'Topic:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SportDropdown<String>(
                  value: _selectedSport,
                  items: topics,
                  labelBuilder: (s) => s,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _selectedSport = value;
                      _resetChatHistory(
                        'Switched category to **$value**. How can I help with venue rules, coaching tips, or sports news?',
                      );
                    });
                  },
                ),
              ),
            ],
          ),
        ),

        // Chat message list
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            itemCount: _messages.length + (_isSending ? 1 : 0),
            itemBuilder: (context, index) {
              if (_isSending && index == _messages.length) {
                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  padding: const EdgeInsets.all(12),
                  color: Colors.white,
                  child: const Text(
                    'AI Coach is typing...',
                    style: TextStyle(
                      color: AppTheme.assistantBubbleText,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                );
              }

              final msg = _messages[index];
              final isUser = msg.sender == 'You';

              return Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(vertical: 6),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isUser ? AppTheme.userBubbleBg : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${msg.sender}:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: isUser
                            ? AppTheme.userBubbleText
                            : AppTheme.assistantBubbleText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      cleanMarkdown(msg.text),
                      style: TextStyle(
                        fontSize: 15,
                        color: isUser
                            ? AppTheme.userBubbleText
                            : AppTheme.assistantBubbleText,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),

        // Input bar
        Container(
          color: AppTheme.card,
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppTheme.cyanBorder),
                  ),
                  child: TextField(
                    controller: _questionController,
                    maxLines: 4,
                    minLines: 1,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                    decoration: const InputDecoration(
                      hintText: 'Query AI Core...',
                      hintStyle: TextStyle(color: Color(0x66FFFFFF)),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSending ? null : _sendQuestion,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.cyan,
                    foregroundColor: AppTheme.background,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: const Text(
                    'Transmit',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
