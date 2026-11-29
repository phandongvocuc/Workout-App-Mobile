class Exercise {
  final int? dbId;
  final String id;
  final String name;
  final String muscleGroup; // e.g. Chest, Back, Legs, Arms, Core, Shoulders, Full Body
  final String exerciseType; // Gym, Cardio, Bodyweight, Stretching
  final String equipment; // e.g. "Bodyweight", "Dumbbell", "Machine", "Barbell"
  final String gifAssetPath; // Supports asset path, local laptop path, /api/media/... or http(s)://...
  final String? youtubeUrl; // optional
  final String instructions; // short text
  final int defaultDurationSec;
  final double? caloriesPerMin;

  const Exercise({
    this.dbId,
    required this.id,
    required this.name,
    required this.muscleGroup,
    required this.exerciseType,
    required this.equipment,
    required this.gifAssetPath,
    this.youtubeUrl,
    required this.instructions,
    this.defaultDurationSec = 30,
    this.caloriesPerMin,
  });

  factory Exercise.fromJson(Map<String, dynamic> json) {
    final numericId = (json['id'] as num?)?.toInt();
    final code = (json['code'] as String?) ?? (numericId?.toString() ?? '');
    return Exercise(
      dbId: numericId,
      id: code,
      name: (json['name'] as String?) ?? '',
      muscleGroup: (json['muscleGroup'] as String?) ?? 'Full Body',
      exerciseType: (json['exerciseType'] as String?) ?? 'Gym',
      equipment: (json['equipment'] as String?) ?? 'Bodyweight',
      gifAssetPath: (json['imageUrl'] as String?) ??
          (json['gifAssetPath'] as String?) ??
          'assets/gifs/push_up.gif',
      youtubeUrl: json['youtubeUrl'] as String?,
      instructions: (json['instructions'] as String?) ?? '',
      defaultDurationSec: (json['defaultDurationSec'] as num?)?.toInt() ?? 30,
      caloriesPerMin: (json['caloriesPerMin'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (dbId != null) 'id': dbId,
      'code': id,
      'name': name,
      'muscleGroup': muscleGroup,
      'exerciseType': exerciseType,
      'equipment': equipment,
      'imageUrl': gifAssetPath,
      'youtubeUrl': youtubeUrl,
      'instructions': instructions,
      'defaultDurationSec': defaultDurationSec,
      if (caloriesPerMin != null) 'caloriesPerMin': caloriesPerMin,
    };
  }
}
