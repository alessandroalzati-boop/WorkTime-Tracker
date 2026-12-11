
import 'package:flutter/material.dart';
import '../widgets/app_widgets.dart';

class SupportCenterScreen extends StatelessWidget {
  const SupportCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Centro Assistenza'),
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Icon(
            Icons.support_agent,
            size: 65,
            color: colors.primary,
          ),
          const SizedBox(height: 12),
          Text(
            'Come possiamo aiutarti?',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 25),

          _SupportCard(
            icon: Icons.chat_bubble_outline,
            title: 'Assistente SmartWork',
            subtitle: 'Ricevi aiuto anche senza Internet',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AssistantChatScreen(),
                ),
              );
            },
          ),

          _SupportCard(
            icon: Icons.mail_outline,
            title: 'Contatta lo sviluppatore',
            subtitle: 'Richiedi assistenza o segnala un problema',
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Contatta lo sviluppatore'),
                  content: const Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sviluppatore: Alessandro Alzati',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 16),
                      Text('Email:'),
                      SelectableText(
                        'worktimeassistent@gmail.com',
                      ),
                      SizedBox(height: 12),
                      Text('Portfolio / GitHub:'),
                      SelectableText(
                        'https://github.com/alessandroalzati-boop',
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Per assistenza, informazioni o segnalazioni '
                        'puoi utilizzare i contatti indicati sopra.',
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Chiudi'),
                    ),
                  ],
                ),
              );
            },
          ),

          _SupportCard(
            icon: Icons.code,
            title: 'Sviluppato da Alessandro Alzati',
            subtitle: 'Portfolio e informazioni sullo sviluppatore',
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Sviluppatore'),
                  content: const Text(
                    'WorkTime è un progetto sviluppato da '
                    'Alessandro Alzati.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Chiudi'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SupportCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SupportCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      color: colors.surface,
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colors.outlineVariant,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(15),
        leading: Icon(
          icon,
          color: colors.primary,
          size: 30,
        ),
        title: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.onSurface,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: colors.onSurfaceVariant,
        ),
        onTap: onTap,
      ),
    );
  }
}

class AssistantChatScreen extends StatefulWidget {
  const AssistantChatScreen({super.key});

  @override
  State<AssistantChatScreen> createState() =>
      _AssistantChatScreenState();
}

class _AssistantChatScreenState extends State<AssistantChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, String>> _messages = [
    {
      'sender': 'assistant',
      'text':
          'Ciao! Sono l’assistente di WorkTime. '
          'Posso aiutarti con le funzionalità dell’app. '
          'Cosa vorresti sapere?',
    },
  ];

  final Map<String, Map<String, dynamic>> _faq = {
    'turno': {
      'keywords': ['turno', 'iniziare', 'avviare', 'timer', 'lavoro'],
      'answer':
          'Per iniziare a registrare il tuo lavoro, '
          'apri la schermata Home e utilizza il pulsante '
          'per avviare il turno.',
    },
    'storico': {
      'keywords': ['storico', 'giorni', 'registrazioni', 'passati'],
      'answer':
          'Nella sezione Storico puoi consultare le giornate '
          'registrate e visualizzare i tuoi orari di lavoro.',
    },
    'straordinari': {
      'keywords': ['straordinari', 'straordinario', 'ore extra'],
      'answer':
          'Gli straordinari vengono calcolati quando superi '
          'il numero di ore giornaliere standard impostato '
          'nelle Impostazioni.',
    },
    'notifiche': {
      'keywords': ['notifiche', 'avviso', 'avvisami', 'avvertimento'],
      'answer':
          'Puoi personalizzare il tempo delle notifiche '
          'dalla sezione Impostazioni > Notifiche.',
    },
    'orario': {
      'keywords': ['orario', 'entrata', 'uscita', 'pausa', 'schedule'],
      'answer':
          'Per modificare gli orari di lavoro, apri '
          'Impostazioni > Orario di lavoro.',
    },
    'sfondo': {
      'keywords': ['sfondo', 'fotografia', 'immagine', 'wallpaper'],
      'answer':
          'Puoi personalizzare lo sfondo da '
          'Impostazioni > Sfondo personalizzato. '
          'Puoi anche ripristinare quello originale.',
    },
    'profilo': {
      'keywords': ['profilo', 'foto', 'avatar'],
      'answer':
          'Nelle Impostazioni trovi la sezione Il mio profilo, '
          'dove puoi modificare o rimuovere la fotografia.',
    },
    'mensile': {
      'keywords': ['mensile', 'mese', 'statistiche', 'riepilogo'],
      'answer':
          'Nella sezione Mensile puoi consultare il riepilogo '
          'delle ore lavorate nel mese.',
    },
  };

  void _sendMessage() {
    final question = _controller.text.trim();

    if (question.isEmpty) return;

    setState(() {
      _messages.add({
        'sender': 'user',
        'text': question,
      });

      _messages.add({
        'sender': 'assistant',
        'text': _findAnswer(question),
      });
    });

    _controller.clear();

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

  String _findAnswer(String question) {
    final normalizedQuestion = question.toLowerCase();

    for (final entry in _faq.entries) {
      final keywords = entry.value['keywords'] as List<String>;

      final matches = keywords.where(
        (keyword) => normalizedQuestion.contains(keyword),
      );

      if (matches.isNotEmpty) {
        return entry.value['answer'] as String;
      }
    }

    return 'Mi dispiace, non ho trovato una risposta '
        'alla tua domanda. Posso aiutarti soltanto con '
        'domande relative alle funzionalità di WorkTime.';
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Assistente WorkTime'),
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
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
                final isUser = message['sender'] == 'user';

                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth:
                          MediaQuery.of(context).size.width * 0.8,
                    ),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isUser
                          ? colors.primary
                          : colors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: isUser
                          ? null
                          : Border.all(
                              color: colors.outlineVariant,
                            ),
                    ),
                    child: Text(
                      message['text']!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isUser
                            ? colors.onPrimary
                            : colors.onSurface,
                        fontSize: 14,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(
                top: BorderSide(
                  color: colors.outlineVariant,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      style: TextStyle(
                        color: colors.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Scrivi una domanda...',
                        hintStyle: TextStyle(
                          color: colors.onSurfaceVariant,
                        ),
                        filled: true,
                        fillColor: colors.surfaceContainerHighest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide(
                            color: colors.outlineVariant,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide(
                            color: colors.primary,
                          ),
                        ),
                        contentPadding:
                            const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: colors.primary,
                    child: IconButton(
                      onPressed: _sendMessage,
                      icon: Icon(
                        Icons.send,
                        color: colors.onPrimary,
                      ),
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
}
