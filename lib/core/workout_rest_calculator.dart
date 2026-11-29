import '../data/models/exercise.dart';

class WorkoutRestCalculator {
  /// Calculates recommended rest time (in seconds) between each consecutive pair
  /// of exercises so the user recovers properly and has time for a 100-200 mL sip.
  static List<int> calculateRestBetweenExercises(List<Exercise> ordered) {
    if (ordered.length <= 1) return const [];

    final rests = <int>[];
    for (var i = 0; i < ordered.length - 1; i++) {
      final current = ordered[i];
      final next = ordered[i + 1];

      int restSec = 45;

      // Compound / heavy equipment or high-output muscle groups need extra recovery
      final equip = current.equipment.toLowerCase();
      final type = current.exerciseType.toLowerCase();
      final muscle = current.muscleGroup.toLowerCase();

      if (equip == 'barbell' ||
          type == 'cardio' ||
          muscle == 'legs' ||
          muscle == 'back' ||
          muscle == 'full body') {
        restSec += 15;
      }

      if (current.defaultDurationSec >= 45) {
        restSec += 15;
      }

      // Consecutive exercises targeting the exact same muscle group get +15s
      if (current.muscleGroup.toLowerCase() == next.muscleGroup.toLowerCase()) {
        restSec += 15;
      }

      rests.add(restSec.clamp(45, 90));
    }
    return rests;
  }

  static int totalSeconds(List<Exercise> ordered, List<int> rests) {
    int total = 0;
    for (final ex in ordered) {
      total += ex.defaultDurationSec;
    }
    for (final r in rests) {
      total += r;
    }
    return total;
  }

  static String formatDuration(int totalSeconds) {
    final mins = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    if (mins == 0) return '${secs}s';
    if (secs == 0) return '${mins}m';
    return '${mins}m ${secs}s';
  }
}
