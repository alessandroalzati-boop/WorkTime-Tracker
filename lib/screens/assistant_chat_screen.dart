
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

class _AssistantChatScreenState
    extends State<AssistantChatScreen> {
  final TextEditingController _messageController =
      TextEditingController();

  final ScrollController _scrollController =
      ScrollController();

  final AssistantService _assistantService =
      AssistantService();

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

  int? _getNavigationIndex(String question) {
    final text = question.toLowerCase();

    if (text.contains('home') ||
        text.contains('pagina iniziale') ||
        text.contains('schermata principale')) {
      return 0;
    }

    if (text.contains('storico') ||
        text.contains('giornate precedenti') ||
        text.contains('giorni lavorati') ||
        text.contains('registrazioni') ||
        text.contains('ieri')) {
      return 1;
    }

    if (text.contains('mensile') ||
        text.contains('riepilogo') ||
        text.contains('ore del mese') ||
        text.contains('totale ore') ||
        text.contains('mese')) {
      return 2;
    }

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
    Navigator.pop(context);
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    // Colori dinamici della chatbot.
    final backgroundColor = theme.scaffoldBackgroundColor;

    final assistantBubbleColor = isDark
        ? const Color(0xFF1B2938)
        : colors.surface;

    final userBubbleColor = colors.primary;

    final primaryTextColor = colors.onSurface;
    final userTextColor = colors.onPrimary;

    final inputBackgroundColor = isDark
        ? const Color(0xFF1B2938)
        : colors.surface;

    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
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

                final int? tabIndex =
                    message['tab'] as int?;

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
                          ? userBubbleColor
                          : assistantBubbleColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isUser
                            ? Colors.transparent
                            : colors.outlineVariant,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.12 : 0.04,
                          ),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          message['text'] as String,
                          style: TextStyle(
                            color: isUser
                                ? userTextColor
                                : primaryTextColor,
                            fontSize: 14,
                            height: 1.5,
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
                                backgroundColor: colors.primary,
                                foregroundColor: colors.onPrimary,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(12),
                                ),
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

          // BARRA DI SCRITTURA
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(
                top: BorderSide(
                  color: colors.outlineVariant,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 14,
                    ),
                    cursorColor: colors.primary,
                    decoration: InputDecoration(
                      hintText: 'Scrivi un messaggio...',
                      hintStyle: TextStyle(
                        color: colors.onSurfaceVariant,
                      ),
                      filled: true,
                      fillColor: inputBackgroundColor,
                      contentPadding:
                          const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: colors.outlineVariant,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: colors.outlineVariant,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: colors.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),

                const SizedBox(width: 8),

                Material(
                  color: colors.primary,
                  shape: const CircleBorder(),
                  child: IconButton(
                    onPressed: _sendMessage,
                    icon: Icon(
                      Icons.send,
                      color: colors.onPrimary,
                    ),
                    tooltip: 'Invia messaggio',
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
