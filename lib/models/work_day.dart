
class WorkDay {
  final int? id;
  final DateTime date;
  final String startTime;
  final String endTime;
  final int breakMinutes;
  final int workedMinutes;
  final bool isInProgress;

  // Minuti di lavoro ordinario previsti dalle Impostazioni.
  final int ordinaryWorkMinutes;

  const WorkDay({
    this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    this.breakMinutes = 60,
    required this.workedMinutes,
    this.isInProgress = false,
    this.ordinaryWorkMinutes = 420,
  });

  // Formatta le ore lavorate.
  String get formattedHours {
    final hours = workedMinutes ~/ 60;
    final minutes = workedMinutes % 60;

    return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
  }

  // Calcola gli straordinari.
  int get overtimeMinutes {
    if (isInProgress) return 0;

    final overtime = workedMinutes - ordinaryWorkMinutes;

    return overtime > 0 ? overtime : 0;
  }

  // Formatta gli straordinari.
  String get formattedOvertime {
    final hours = overtimeMinutes ~/ 60;
    final minutes = overtimeMinutes % 60;

    return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
  }

  // Formatta la data.
  String get formattedDate {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}
