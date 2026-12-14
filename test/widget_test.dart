import 'package:flutter_test/flutter_test.dart';
import 'package:hydrofit/core/strings.dart';
import 'package:hydrofit/core/workout_rest_calculator.dart';
import 'package:hydrofit/data/models/exercise.dart';
import 'package:hydrofit/data/models/schedule_item.dart';
import 'package:hydrofit/data/models/user_model.dart';
import 'package:hydrofit/data/seed/exercises.dart';
import 'package:hydrofit/data/seed/meals.dart';

void main() {
  test('Seed exercises contain at least 40 items across all muscle groups', () {
    expect(seedExercises.length, greaterThanOrEqualTo(40));

    final muscleGroups = seedExercises.map((e) => e.muscleGroup).toSet();
    expect(muscleGroups.contains('Chest'), isTrue);
    expect(muscleGroups.contains('Back'), isTrue);
    expect(muscleGroups.contains('Legs'), isTrue);
    expect(muscleGroups.contains('Shoulders'), isTrue);
    expect(muscleGroups.contains('Arms'), isTrue);
    expect(muscleGroups.contains('Core'), isTrue);
    expect(muscleGroups.contains('Full Body'), isTrue);
  });

  test('Seed meals contain at least 25 items spanning ~300 to ~900 kcal', () {
    expect(seedMeals.length, greaterThanOrEqualTo(25));

    final categories = seedMeals.map((m) => m.category).toSet();
    expect(categories.contains('Breakfast'), isTrue);
    expect(categories.contains('Lunch'), isTrue);
    expect(categories.contains('Dinner'), isTrue);
    expect(categories.contains('Snack'), isTrue);

    final calories = seedMeals.map((m) => m.calories).toList();
    expect(calories.any((c) => c <= 350), isTrue);
    expect(calories.any((c) => c >= 650), isTrue);

    for (final meal in seedMeals) {
      expect(meal.sourceName.trim(), isNotEmpty);
      expect(meal.sourceUrl.startsWith('https://'), isTrue);
    }
  });

  test('App strings and branding are configured for HydroFit Gym & Fitness Center', () {
    expect(AppStrings.appName, 'HydroFit');
    expect(AppStrings.businessName, 'HydroFit Gym & Fitness Center');
    expect(AppStrings.navTraining, isNotEmpty);
    expect(AppStrings.navDiet, isNotEmpty);
    expect(AppStrings.navSchedule, isNotEmpty);
    expect(AppStrings.navAccount, isNotEmpty);
  });

  test('UserModel parses JSON and detects admin vs user role', () {
    final admin = UserModel.fromJson({
      'id': 0,
      'email': 'admin@hydrofit.com',
      'fullName': 'HydroFit Administrator',
      'role': 'ADMIN',
      'active': true,
    });
    expect(admin.isAdmin, isTrue);
    expect(admin.initials, 'HA');

    final member = UserModel.fromJson({
      'id': 1,
      'email': 'member@hydrofit.com',
      'fullName': 'Alex Rivera',
      'membershipTier': 'HydroFit Pro',
      'fitnessGoal': 'Muscle Gain',
      'heightCm': 178.0,
      'weightKg': 75.5,
      'role': 'USER',
      'active': true,
    });
    expect(member.isAdmin, isFalse);
    expect(member.initials, 'AR');
    expect(member.membershipTier, 'HydroFit Pro');
  });

  test('WorkoutRestCalculator computes rest intervals and ScheduleItem preserves exercise order', () {
    const ex1 = Exercise(
      id: 'chest_pushup',
      name: 'Standard Push-Up',
      muscleGroup: 'Chest',
      exerciseType: 'Bodyweight',
      equipment: 'Bodyweight',
      gifAssetPath: 'assets/gifs/push_up.gif',
      instructions: 'Push up',
      defaultDurationSec: 30,
    );
    const ex2 = Exercise(
      id: 'chest_bench_press',
      name: 'Barbell Bench Press',
      muscleGroup: 'Chest',
      exerciseType: 'Gym',
      equipment: 'Barbell',
      gifAssetPath: 'assets/gifs/push_up.gif',
      instructions: 'Bench press',
      defaultDurationSec: 45,
    );
    const ex3 = Exercise(
      id: 'legs_squat',
      name: 'Barbell Back Squat',
      muscleGroup: 'Legs',
      exerciseType: 'Gym',
      equipment: 'Barbell',
      gifAssetPath: 'assets/gifs/jumping_jacks.gif',
      instructions: 'Squat',
      defaultDurationSec: 60,
    );

    final rests = WorkoutRestCalculator.calculateRestBetweenExercises([ex1, ex2, ex3]);
    expect(rests.length, 2);
    expect(rests[0], inInclusiveRange(45, 90));
    expect(rests[1], inInclusiveRange(45, 90));

    final item = ScheduleItem(
      id: 10,
      dayOfWeek: 1,
      timeHour: 7,
      timeMinute: 30,
      title: 'Upper + Lower Mix',
      createdAt: 1000,
      exerciseIds: [ex1.id, ex2.id, ex3.id],
      restSecondsList: rests,
    );
    final restored = ScheduleItem.fromMap(item.toMap());
    expect(restored.exerciseIds, ['chest_pushup', 'chest_bench_press', 'legs_squat']);
    expect(restored.restSecondsList, rests);
  });
}
