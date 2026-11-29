class WaterHistoryEntry {
  final int id;
  final int userId;
  final int amountMl;
  final String drinkContext; // 'WORKOUT_REST' or 'NORMAL'
  final int dailyTargetMl;
  final String? exerciseName;
  final String? note;
  final DateTime recordedAt;

  const WaterHistoryEntry({
    required this.id,
    required this.userId,
    required this.amountMl,
    required this.drinkContext,
    required this.dailyTargetMl,
    this.exerciseName,
    this.note,
    required this.recordedAt,
  });

  bool get isWorkoutRest => drinkContext.toUpperCase() == 'WORKOUT_REST';

  factory WaterHistoryEntry.fromJson(Map<String, dynamic> json) {
    return WaterHistoryEntry(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      amountMl: (json['amountMl'] as num?)?.toInt() ?? 0,
      drinkContext: (json['drinkContext'] as String?) ?? 'NORMAL',
      dailyTargetMl: (json['dailyTargetMl'] as num?)?.toInt() ?? 2000,
      exerciseName: json['exerciseName'] as String?,
      note: json['note'] as String?,
      recordedAt: DateTime.tryParse((json['recordedAt'] as String?) ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}

class WaterSummary {
  final int todayTotalMl;
  final int dailyTargetMl;
  final int remainingMl;
  final int exceededMl;
  final bool targetReached;
  final List<WaterHistoryEntry> records;

  const WaterSummary({
    required this.todayTotalMl,
    required this.dailyTargetMl,
    required this.remainingMl,
    required this.exceededMl,
    required this.targetReached,
    required this.records,
  });

  factory WaterSummary.fromJson(Map<String, dynamic> json) {
    final rawRecords = (json['records'] as List<dynamic>?) ?? [];
    return WaterSummary(
      todayTotalMl: (json['todayTotalMl'] as num?)?.toInt() ?? 0,
      dailyTargetMl: (json['dailyTargetMl'] as num?)?.toInt() ?? 2000,
      remainingMl: (json['remainingMl'] as num?)?.toInt() ?? 0,
      exceededMl: (json['exceededMl'] as num?)?.toInt() ?? 0,
      targetReached: (json['targetReached'] as bool?) ?? false,
      records: rawRecords
          .map((e) => WaterHistoryEntry.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}
