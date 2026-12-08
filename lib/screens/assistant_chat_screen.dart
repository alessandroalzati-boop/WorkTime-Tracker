
import 'package:flutter/material.dart';

import '../services/assistant_service.dart';

class AssistantChatScreen extends StatefulWidget {
  final ValueChanged<int> onNavigateToTab;

  const AssistantChatScreen({
    super.key,
    required this.onNavigateToTab,
  });

  @override
  State<AssistantChatScreen> createState() =>
      _AssistantChatScreenState();
}

class _AssistantChatScreenState extends State<AssistantChatScreen> {
  final TextEditingController _messageController =
      TextEditingController();

  final ScrollController _scrollController = ScrollController();

  final AssistantService _assistantService = AssistantService();

  final List<Map<String, dynamic>> _messages = [
    {
      'role': 'assistant',
      'text':
          'Ciao! Sono WorkTime Assistant. 👋\n\n'
          'Posso aiutarti a utilizzare WorkTime e trovare '
          'le impostazioni che stai cercando.\n\n'
          'Cosa vuoi sapere?',
      'tab': null,
    },
  ];

  // Riconosce quale sezione aprire in base alla domanda.
  int? _getNavigationIndex(String question) {
    final text = question.toLowerCase();

    // Home
    if (text.contains('home') ||
        text.contains('pagina iniziale') ||
        text.contains('schermata principale')) {
      return 0;
    }

    // Storico
    if (text.contains('storico') ||
        text.contains('giornate precedenti') ||
        text.contains('giorni lavorati') ||
        text.contains('registrazioni') ||
        text.contains('ieri')) {
      return 1;
    }

    // Mensile
    if (text.contains('mensile') ||
        text.contains('riepilogo') ||
        text.contains('ore del mese') ||
        text.contains('totale ore') ||
        text.contains('mese')) {
      return 2;
    }

    // Impostazioni
    if (text.contains('impostazioni') ||
        text.contains('orario') ||
        text.contains('orari') ||
        text.contains('pausa') ||
        text.contains('notifiche') ||
        text.contains('promemoria') ||
        text.contains('turno')) {
      return 3;
    }

    return null;
  }

  String _getTabName(int index) {
    switch (index) {
      case 0:
        return 'Home';
      case 1:
        return 'Storico';
      case 2:
        return 'Mensile';
      case 3:
        return 'Impostazioni';
      default:
        return 'Schermata';
    }
  }

  void _openSection(int index) {
    // Torna alla navigazione principale.
    Navigator.pop(context);

    // Seleziona la sezione richiesta.
    widget.onNavigateToTab(index);
  }

  void _sendMessage() {
    final text = _messageController.text.trim();

    if (text.isEmpty) return;

    final response = _assistantService.getResponse(text);
    final navigationIndex = _getNavigationIndex(text);

    setState(() {
      _messages.add({
        'role': 'user',
        'text': text,
        'tab': null,
      });

      _messages.add({
        'role': 'assistant',
        'text': response,
        'tab': navigationIndex,
      });

      _messageController.clear();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.smart_toy_outlined),
            SizedBox(width: 10),
            Text('WorkTime Assistant'),
          ],
        ),
      ),

      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isUser = message['role'] == 'user';

                final int? tabIndex = message['tab'] as int?;

                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(
                      maxWidth: 300,
                    ),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isUser
                          ? const Color(0xFF2E7D5B)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          message['text'] as String,
                          style: TextStyle(
                            color: isUser
                                ? Colors.white
                                : Colors.black87,
                          ),
                        ),

                        if (!isUser && tabIndex != null) ...[
                          const SizedBox(height: 12),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                _openSection(tabIndex);
                              },
                              icon: const Icon(
                                Icons.open_in_new,
                                size: 18,
                              ),
                              label: Text(
                                'Apri ${_getTabName(tabIndex)}',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    const Color(0xFF2E7D5B),
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Scrivi un messaggio...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),

                const SizedBox(width: 8),

                IconButton(
                  onPressed: _sendMessage,
                  icon: const Icon(
                    Icons.send,
                    color: Color(0xFF2E7D5B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
