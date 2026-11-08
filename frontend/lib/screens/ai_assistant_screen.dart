import 'package:flutter/material.dart';

import '../services/api_service.dart';

class AIAssistantScreen extends StatefulWidget {
  const AIAssistantScreen({super.key});

  @override
  State<AIAssistantScreen> createState() => _AIAssistantScreenState();
}

class _AIAssistantScreenState extends State<AIAssistantScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isLoading = false;

  final List<Map<String, dynamic>> _messages = [
    {
      'isUser': false,
      'message':
          'Hello! 👋 I am your AI Grievance Assistant.\n\n'
          'Ask me about fees, exams, attendance, scholarships, academic '
          'rules, hostel issues, and other college services. '
          'I will search the available university regulations to help you.',
      'sources': <dynamic>[],
    },
  ];

  Future<void> _sendMessage([String? suggestedMessage]) async {
    final message = (suggestedMessage ?? _messageController.text).trim();

    if (message.isEmpty || _isLoading) return;

    _messageController.clear();

    setState(() {
      _messages.add({
        'isUser': true,
        'message': message,
        'sources': <dynamic>[],
      });
      _isLoading = true;
    });

    _scrollToBottom();

    try {
      // Calls the existing FastAPI /api/policy/ask endpoint.
      // ApiService.askPolicyQuestion requires a named parameter.
      final result = await ApiService.askPolicyQuestion(question: message);

      if (!mounted) return;

      final answer = _extractAnswer(result);
      final sources = _extractSources(result);

      setState(() {
        _messages.add({'isUser': false, 'message': answer, 'sources': sources});
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _messages.add({
          'isUser': false,
          'message':
              'Sorry, I could not retrieve an answer from the policy '
              'knowledge base.\n\n'
              'Please check that the backend and RAG services are running, '
              'then try again.\n\n'
              'Details: ${_cleanError(e)}',
          'sources': <dynamic>[],
          'isError': true,
        });
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        _scrollToBottom();
      }
    }
  }

  String _extractAnswer(dynamic result) {
    if (result is Map) {
      for (final key in [
        'answer',
        'response',
        'result',
        'message',
        'response_text',
      ]) {
        final value = result[key];

        if (value is String && value.trim().isNotEmpty) {
          return value.trim();
        }
      }
    }

    return 'The policy service responded, but I could not identify its '
        'answer field. Please check the response format from /api/policy/ask.';
  }

  List<dynamic> _extractSources(dynamic result) {
    if (result is! Map) return [];

    for (final key in [
      'sources',
      'citations',
      'references',
      'source_documents',
    ]) {
      final value = result[key];

      if (value is List) {
        return value;
      }
    }

    return [];
  }

  String _sourceText(dynamic source) {
    if (source is String) return source;

    if (source is Map) {
      final parts = <String>[];

      for (final key in [
        'source',
        'filename',
        'file_name',
        'document',
        'title',
        'page',
        'page_number',
        'content',
        'text',
      ]) {
        final value = source[key];

        if (value != null && value.toString().trim().isNotEmpty) {
          parts.add('$key: ${value.toString().trim()}');
        }
      }

      return parts.isEmpty ? source.toString() : parts.join('\n');
    }

    return source.toString();
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Grievance Assistant'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_isLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isLoading && index == _messages.length) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 12),
                          Text('Searching university regulations...'),
                        ],
                      ),
                    ),
                  );
                }

                final message = _messages[index];
                final bool isUser = message['isUser'] == true;
                final bool isError = message['isError'] == true;
                final List<dynamic> sources =
                    message['sources'] as List<dynamic>? ?? [];

                final Color bubbleColor = isUser
                    ? theme.colorScheme.primary
                    : isError
                    ? theme.colorScheme.errorContainer
                    : theme.colorScheme.surfaceContainerHighest;

                final Color textColor = isUser
                    ? theme.colorScheme.onPrimary
                    : isError
                    ? theme.colorScheme.onErrorContainer
                    : theme.colorScheme.onSurface;

                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 380),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: bubbleColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText(
                          message['message'] as String? ?? '',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 15,
                            height: 1.4,
                          ),
                        ),
                        if (!isUser && sources.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Divider(color: theme.colorScheme.outlineVariant),
                          Text(
                            'Sources',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ...sources.map((source) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.description_outlined,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: SelectableText(
                                      _sourceText(source),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Suggested questions
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _suggestionChip(
                  'Fee issue',
                  'What do the university regulations say about college fees?',
                ),
                _suggestionChip(
                  'Exam issue',
                  'What are the university examination rules?',
                ),
                _suggestionChip(
                  'Scholarship',
                  'What rules apply to student scholarships?',
                ),
                _suggestionChip(
                  'Attendance',
                  'What are the university attendance requirements?',
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Message input
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Ask about university policies...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 24,
                    child: IconButton(
                      tooltip: 'Send question',
                      onPressed: _isLoading ? null : () => _sendMessage(),
                      icon: const Icon(Icons.send),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _suggestionChip(String label, String message) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        label: Text(label),
        onPressed: _isLoading ? null : () => _sendMessage(message),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
