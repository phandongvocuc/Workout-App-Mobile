class DailyGoalEntry {
  final int id;
  final int userId;
  final String weekStartDate;
  final int dayOfWeek;
  final String goalDate;
  final String goalTitle;
  final int targetDurationMin;
  final int targetExercises;
  final int completedExercises;
  final String intensityLevel; // LOW, MEDIUM, HIGH
  final String status; // PLANNED, COMPLETED, PARTIAL, MISSED
  final int adherencePercent;
  final String? notes;

  const DailyGoalEntry({
    required this.id,
    required this.userId,
    required this.weekStartDate,
    required this.dayOfWeek,
    required this.goalDate,
    required this.goalTitle,
    required this.targetDurationMin,
    required this.targetExercises,
    required this.completedExercises,
    required this.intensityLevel,
    required this.status,
    required this.adherencePercent,
    this.notes,
  });

  factory DailyGoalEntry.fromJson(Map<String, dynamic> json) {
    return DailyGoalEntry(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      weekStartDate: (json['weekStartDate'] as String?) ?? '',
      dayOfWeek: (json['dayOfWeek'] as num?)?.toInt() ?? 1,
      goalDate: (json['goalDate'] as String?) ?? '',
      goalTitle: (json['goalTitle'] as String?) ?? '',
      targetDurationMin: (json['targetDurationMin'] as num?)?.toInt() ?? 45,
      targetExercises: (json['targetExercises'] as num?)?.toInt() ?? 5,
      completedExercises: (json['completedExercises'] as num?)?.toInt() ?? 0,
      intensityLevel: (json['intensityLevel'] as String?) ?? 'MEDIUM',
      status: (json['status'] as String?) ?? 'PLANNED',
      adherencePercent: (json['adherencePercent'] as num?)?.toInt() ?? 0,
      notes: json['notes'] as String?,
    );
  }

  String get dayShortName {
    switch (dayOfWeek) {
      case 1:
        return 'MON';
      case 2:
        return 'TUE';
      case 3:
        return 'WED';
      case 4:
        return 'THU';
      case 5:
        return 'FRI';
      case 6:
        return 'SAT';
      case 7:
        return 'SUN';
      default:
        return 'DAY';
    }
  }
}

class WeeklyGoalSummary {
  final String weekStartDate;
  final int totalGoals;
  final int completedGoals;
  final int partialGoals;
  final int missedGoals;
  final int plannedGoals;
  final int weeklyAdherencePercent;
  final List<DailyGoalEntry> goals;

  const WeeklyGoalSummary({
    required this.weekStartDate,
    required this.totalGoals,
    required this.completedGoals,
    required this.partialGoals,
    required this.missedGoals,
    required this.plannedGoals,
    required this.weeklyAdherencePercent,
    required this.goals,
  });

  factory WeeklyGoalSummary.fromJson(Map<String, dynamic> json) {
    final rawGoals = (json['goals'] as List<dynamic>?) ?? [];
    return WeeklyGoalSummary(
      weekStartDate: (json['weekStartDate'] as String?) ?? '',
      totalGoals: (json['totalGoals'] as num?)?.toInt() ?? 0,
      completedGoals: (json['completedGoals'] as num?)?.toInt() ?? 0,
      partialGoals: (json['partialGoals'] as num?)?.toInt() ?? 0,
      missedGoals: (json['missedGoals'] as num?)?.toInt() ?? 0,
      plannedGoals: (json['plannedGoals'] as num?)?.toInt() ?? 0,
      weeklyAdherencePercent: (json['weeklyAdherencePercent'] as num?)?.toInt() ?? 0,
      goals: rawGoals
          .map((e) => DailyGoalEntry.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

class WeekOverview {
  final String weekStartDate;
  final String weekEndDate;
  final int totalSessions;
  final int completedSessions;
  final int partialSessions;
  final int missedSessions;
  final int plannedSessions;
  final int weeklyAdherencePercent;
  final int highIntensityCount;
  final int mediumIntensityCount;
  final int lowIntensityCount;
  final int totalDurationMin;

  const WeekOverview({
    required this.weekStartDate,
    required this.weekEndDate,
    required this.totalSessions,
    required this.completedSessions,
    required this.partialSessions,
    required this.missedSessions,
    required this.plannedSessions,
    required this.weeklyAdherencePercent,
    required this.highIntensityCount,
    required this.mediumIntensityCount,
    required this.lowIntensityCount,
    required this.totalDurationMin,
  });

  factory WeekOverview.fromJson(Map<String, dynamic> json) {
    return WeekOverview(
      weekStartDate: (json['weekStartDate'] as String?) ?? '',
      weekEndDate: (json['weekEndDate'] as String?) ?? '',
      totalSessions: (json['totalSessions'] as num?)?.toInt() ?? 0,
      completedSessions: (json['completedSessions'] as num?)?.toInt() ?? 0,
      partialSessions: (json['partialSessions'] as num?)?.toInt() ?? 0,
      missedSessions: (json['missedSessions'] as num?)?.toInt() ?? 0,
      plannedSessions: (json['plannedSessions'] as num?)?.toInt() ?? 0,
      weeklyAdherencePercent: (json['weeklyAdherencePercent'] as num?)?.toInt() ?? 0,
      highIntensityCount: (json['highIntensityCount'] as num?)?.toInt() ?? 0,
      mediumIntensityCount: (json['mediumIntensityCount'] as num?)?.toInt() ?? 0,
      lowIntensityCount: (json['lowIntensityCount'] as num?)?.toInt() ?? 0,
      totalDurationMin: (json['totalDurationMin'] as num?)?.toInt() ?? 0,
    );
  }
}
