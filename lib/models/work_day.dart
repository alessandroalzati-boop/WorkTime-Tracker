
enum WorkDayType {
  work,
  holiday,
}

class WorkDay {
  final int? id;
  final DateTime date;
  final String startTime;
  final String endTime;
  final int breakMinutes;
  final int workedMinutes;
  final bool isInProgress;
  final int ordinaryWorkMinutes;
  final WorkDayType type;

  const WorkDay({
    this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    this.breakMinutes = 60,
    required this.workedMinutes,
    this.isInProgress = false,
    this.ordinaryWorkMinutes = 420,
    this.type = WorkDayType.work,
  });

  bool get isHoliday => type == WorkDayType.holiday;

  String get formattedHours {
    if (isHoliday) return 'Ferie';

    final hours = workedMinutes ~/ 60;
    final minutes = workedMinutes % 60;

    return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
  }

  int get overtimeMinutes {
    if (isInProgress || isHoliday) return 0;

    final overtime = workedMinutes - ordinaryWorkMinutes;

    return overtime > 0 ? overtime : 0;
  }

  String get formattedOvertime {
    final hours = overtimeMinutes ~/ 60;
    final minutes = overtimeMinutes % 60;

    return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
  }

  String get formattedDate {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}
