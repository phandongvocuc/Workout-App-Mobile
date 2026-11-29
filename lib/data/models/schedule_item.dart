class ScheduleItem {
  final int? id;
  final int dayOfWeek; // 1=Mon ... 7=Sun
  final int timeHour; // 0-23
  final int timeMinute; // 0-59
  final String title;
  final String? description;
  final int createdAt;
  final List<String> exerciseIds; // Ordered list: first selected -> trained first
  final List<int> restSecondsList; // Rest duration (sec) after exercise[i]

  const ScheduleItem({
    this.id,
    required this.dayOfWeek,
    required this.timeHour,
    required this.timeMinute,
    required this.title,
    this.description,
    required this.createdAt,
    this.exerciseIds = const [],
    this.restSecondsList = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'day_of_week': dayOfWeek,
      'time_hour': timeHour,
      'time_minute': timeMinute,
      'title': title,
      'description': description,
      'created_at': createdAt,
      'exercise_ids': exerciseIds,
      'rest_seconds_list': restSecondsList,
    };
  }

  factory ScheduleItem.fromMap(Map<String, dynamic> map) {
    final rawIds = map['exercise_ids'] as List<dynamic>? ?? const [];
    final rawRests = map['rest_seconds_list'] as List<dynamic>? ?? const [];
    return ScheduleItem(
      id: map['id'] as int?,
      dayOfWeek: map['day_of_week'] as int,
      timeHour: map['time_hour'] as int,
      timeMinute: map['time_minute'] as int,
      title: map['title'] as String,
      description: map['description'] as String?,
      createdAt: map['created_at'] as int,
      exerciseIds: rawIds.map((e) => e.toString()).toList(),
      restSecondsList: rawRests.map((e) => (e as num).toInt()).toList(),
    );
  }

  factory ScheduleItem.fromJson(Map<String, dynamic> json) {
    final rawIds = json['exerciseIds'] as List<dynamic>? ?? const [];
    final rawRests = json['restSecondsList'] as List<dynamic>? ?? const [];
    final createdIso = json['createdAt'] as String?;
    final parsedCreated = createdIso != null
        ? (DateTime.tryParse(createdIso)?.millisecondsSinceEpoch ??
            DateTime.now().millisecondsSinceEpoch)
        : DateTime.now().millisecondsSinceEpoch;

    return ScheduleItem(
      id: (json['id'] as num?)?.toInt(),
      dayOfWeek: (json['dayOfWeek'] as num?)?.toInt() ?? 1,
      timeHour: (json['timeHour'] as num?)?.toInt() ?? 7,
      timeMinute: (json['timeMinute'] as num?)?.toInt() ?? 0,
      title: (json['title'] as String?) ?? '',
      description: json['description'] as String?,
      createdAt: parsedCreated,
      exerciseIds: rawIds.map((e) => e.toString()).toList(),
      restSecondsList: rawRests.map((e) => (e as num).toInt()).toList(),
    );
  }

  ScheduleItem copyWith({
    int? id,
    int? dayOfWeek,
    int? timeHour,
    int? timeMinute,
    String? title,
    String? description,
    int? createdAt,
    List<String>? exerciseIds,
    List<int>? restSecondsList,
  }) {
    return ScheduleItem(
      id: id ?? this.id,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      timeHour: timeHour ?? this.timeHour,
      timeMinute: timeMinute ?? this.timeMinute,
      title: title ?? this.title,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      exerciseIds: exerciseIds ?? this.exerciseIds,
      restSecondsList: restSecondsList ?? this.restSecondsList,
    );
  }

  String get formattedTime {
    final hourStr = timeHour.toString().padLeft(2, '0');
    final minuteStr = timeMinute.toString().padLeft(2, '0');
    return '$hourStr:$minuteStr';
  }

  String get dayName {
    switch (dayOfWeek) {
      case 1:
        return 'Monday';
      case 2:
        return 'Tuesday';
      case 3:
        return 'Wednesday';
      case 4:
        return 'Thursday';
      case 5:
        return 'Friday';
      case 6:
        return 'Saturday';
      case 7:
        return 'Sunday';
      default:
        return 'Unknown';
    }
  }
}
