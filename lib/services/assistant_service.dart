
class AssistantService {
  String getResponse(String question) {
    final text = question.toLowerCase().trim();

    // CONTATTARE LO SVILUPPATORE
    if (_containsAny(text, [
      'sviluppatore',
      'contattare lo sviluppatore',
      'contatta sviluppatore',
      'contattare sviluppatore',
      'parlare con lo sviluppatore',
      'aiuto sviluppatore',
      'assistenza tecnica',
      'segnalare un problema',
      'segnalare un errore',
      'segnalazione',
      'bug',
      'problema con app',
      'problema applicazione',
      'contatto',
      'email sviluppatore',
      'mail sviluppatore',
    ])) {
      return 'Per ricevere informazioni o assistenza puoi contattare '
          'lo sviluppatore di WorkTime. 😊\n\n'
          'Sviluppatore: Alessandro Alzati\n\n'
          'Portfolio e profilo sviluppatore:\n'
          'https://github.com/alessandroalzati-boop\n\n'
          'Email per informazioni e assistenza:\n'
          'worktimeassistent@gmail.com\n\n'
          'Puoi scrivere una email per ricevere supporto, '
          'richiedere informazioni o segnalare eventuali problemi.';
    }

    // ORARI DI LAVORO
    if (_containsAny(text, [
      'orario',
      'orari',
      'inizio lavoro',
      'fine lavoro',
      'pausa',
      'turno',
      'modificare orario',
    ])) {
      return 'Per modificare i tuoi orari di lavoro:\n\n'
          '1. Apri Impostazioni.\n'
          '2. Cerca Impostazioni di lavoro.\n'
          '3. Modifica gli orari e la durata della pausa.\n\n'
          'Puoi trovare tutte le opzioni direttamente nella schermata Impostazioni.';
    }

    // STORICO
    if (_containsAny(text, [
      'storico',
      'giornate precedenti',
      'giorni lavorati',
      'registrazioni',
      'lavorato ieri',
    ])) {
      return 'Puoi consultare le tue giornate lavorative '
          'aprendo la sezione Storico dalla barra inferiore.\n\n'
          'Qui puoi controllare le registrazioni dei giorni precedenti.';
    }

    // RIEPILOGO MENSILE
    if (_containsAny(text, [
      'mensile',
      'riepilogo',
      'mese',
      'ore del mese',
      'totale ore',
    ])) {
      return 'Per controllare il riepilogo delle ore lavorate:\n\n'
          '1. Apri la sezione Mensile.\n'
          '2. Seleziona il mese che vuoi consultare.\n\n'
          'Troverai il riepilogo delle tue attività.';
    }

    // FERIE
    if (_containsAny(text, [
      'ferie',
      'giorno libero',
      'vacanza',
    ])) {
      return 'Puoi impostare una giornata come ferie direttamente '
          'dalla Home, utilizzando il pulsante '
          '"Imposta oggi come ferie".\n\n'
          'Prima di confermare, controlla attentamente la giornata selezionata.';
    }

    // NOTIFICHE
    if (_containsAny(text, [
      'notifiche',
      'notifica',
      'avvisi',
      'promemoria',
    ])) {
      return 'Puoi controllare le impostazioni delle notifiche '
          'dalla sezione Impostazioni.\n\n'
          'Le notifiche ti aiutano a ricordare la durata del turno.';
    }

    // ASSISTENZA GENERALE
    if (_containsAny(text, [
      'aiuto',
      'aiutami',
      'assistenza',
      'come funziona',
    ])) {
      return 'Certamente! 😊\n\n'
          'Posso aiutarti a trovare:\n'
          '- Impostazioni degli orari\n'
          '- Storico delle giornate\n'
          '- Riepilogo mensile\n'
          '- Gestione delle ferie\n'
          '- Notifiche\n'
          '- Contatti dello sviluppatore';
    }

    // RISPOSTA NON RICONOSCIUTA
    return 'Non ho ancora capito bene la tua domanda. 😅\n\n'
        'Prova a chiedermi qualcosa sugli orari, '
        'sullo storico, sulle ferie, sulle notifiche '
        'oppure su come contattare lo sviluppatore.';
  }

  // CONTROLLA SE LA DOMANDA CONTIENE UNA PAROLA CHIAVE
  bool _containsAny(String text, List<String> keywords) {
    return keywords.any((keyword) => text.contains(keyword));
  }
}
