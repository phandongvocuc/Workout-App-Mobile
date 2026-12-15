import 'package:flutter_test/flutter_test.dart';
import 'package:hydrofit/core/health_calculator.dart';
import 'package:hydrofit/core/strings.dart';
import 'package:hydrofit/core/workout_rest_calculator.dart';
import 'package:hydrofit/data/models/daily_goal_history.dart';
import 'package:hydrofit/data/models/exercise.dart';
import 'package:hydrofit/data/models/meal.dart';
import 'package:hydrofit/data/models/schedule_item.dart';
import 'package:hydrofit/data/models/user_model.dart';
import 'package:hydrofit/data/models/water_history.dart';
import 'package:hydrofit/data/seed/exercises.dart';
import 'package:hydrofit/data/seed/meals.dart';

void main() {
  group('Seed Data & AppStrings', () {
    // TC01
    test('TC01: Seed exercises contain at least 40 items across all muscle groups', () {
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

    // TC02
    test('TC02: Seed exercises have unique IDs and positive durations', () {
      final ids = seedExercises.map((e) => e.id).toSet();
      expect(ids.length, seedExercises.length);
      for (final ex in seedExercises) {
        expect(ex.id.trim(), isNotEmpty);
        expect(ex.name.trim(), isNotEmpty);
        expect(ex.defaultDurationSec, greaterThan(0));
      }
    });

    // TC03
    test('TC03: Seed meals contain at least 25 items spanning ~300 to ~900 kcal', () {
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

    // TC04
    test('TC04: Seed meals have unique IDs and non-empty ingredients', () {
      final ids = seedMeals.map((m) => m.id).toSet();
      expect(ids.length, seedMeals.length);
      for (final meal in seedMeals) {
        expect(meal.ingredients, isNotEmpty);
        expect(meal.calories, greaterThan(0));
      }
    });

    // TC05
    test('TC05: App strings and branding are configured for HydroFit Gym & Fitness Center', () {
      expect(AppStrings.appName, 'HydroFit');
      expect(AppStrings.businessName, 'HydroFit Gym & Fitness Center');
      expect(AppStrings.navTraining, isNotEmpty);
      expect(AppStrings.navDiet, isNotEmpty);
      expect(AppStrings.navSchedule, isNotEmpty);
      expect(AppStrings.navAccount, isNotEmpty);
    });

    // TC06
    test('TC06: Seed exercises cover all 4 equipment categories', () {
      final equipments = seedExercises.map((e) => e.equipment).toSet();
      expect(equipments.contains('Bodyweight'), isTrue);
      expect(equipments.contains('Dumbbell'), isTrue);
      expect(equipments.contains('Barbell'), isTrue);
      expect(equipments.contains('Machine'), isTrue);
    });
  });

  group('HealthCalculator', () {
    // TC07
    test('TC07: calculateBmi computes accurate BMI for valid height and weight', () {
      final bmi = HealthCalculator.calculateBmi(heightCm: 175, weightKg: 70);
      expect(bmi, isNotNull);
      expect(bmi!, closeTo(22.86, 0.01));
    });

    // TC08
    test('TC08: calculateBmi returns null when height or weight is null or non-positive', () {
      expect(HealthCalculator.calculateBmi(heightCm: null, weightKg: 70), isNull);
      expect(HealthCalculator.calculateBmi(heightCm: 175, weightKg: null), isNull);
      expect(HealthCalculator.calculateBmi(heightCm: 0, weightKg: 70), isNull);
      expect(HealthCalculator.calculateBmi(heightCm: 175, weightKg: -5), isNull);
    });

    // TC09
    test('TC09: bmiCategory classifies Underweight, Normal, Overweight, and Obese', () {
      expect(HealthCalculator.bmiCategory(17.5), 'Underweight');
      expect(HealthCalculator.bmiCategory(22.0), 'Normal');
      expect(HealthCalculator.bmiCategory(27.5), 'Overweight');
      expect(HealthCalculator.bmiCategory(31.0), 'Obese');
    });

    // TC10
    test('TC10: calculateBmr computes Mifflin-St Jeor accurately for Male', () {
      final bmr = HealthCalculator.calculateBmr(
        heightCm: 176,
        weightKg: 74,
        age: 29,
        gender: 'Male',
      );
      // (10*74) + (6.25*176) - (5*29) + 5 = 740 + 1100 - 145 + 5 = 1700
      expect(bmr, closeTo(1700.0, 0.01));
    });

    // TC11
    test('TC11: calculateBmr computes Mifflin-St Jeor accurately for Female', () {
      final bmr = HealthCalculator.calculateBmr(
        heightCm: 160,
        weightKg: 55,
        age: 25,
        gender: 'Female',
      );
      // (10*55) + (6.25*160) - (5*25) - 161 = 550 + 1000 - 125 - 161 = 1264
      expect(bmr, closeTo(1264.0, 0.01));
    });

    // TC12
    test('TC12: calculateBmr returns null for invalid or missing inputs', () {
      expect(
        HealthCalculator.calculateBmr(heightCm: 170, weightKg: 65, age: null, gender: 'Male'),
        isNull,
      );
      expect(
        HealthCalculator.calculateBmr(heightCm: 170, weightKg: 65, age: 25, gender: 'Other'),
        isNull,
      );
      expect(
        HealthCalculator.calculateBmr(heightCm: 170, weightKg: 65, age: 0, gender: 'Male'),
        isNull,
      );
    });

    // TC13
    test('TC13: calculateMinDailyBurn equals BMR multiplied by 1.2 sedentary factor', () {
      final burn = HealthCalculator.calculateMinDailyBurn(
        heightCm: 176,
        weightKg: 74,
        age: 29,
        gender: 'Male',
      );
      expect(burn, closeTo(2040.0, 0.01));
    });

    // TC14
    test('TC14: calculateWaterLiters computes weight * 0.035 and rejects invalid weight', () {
      expect(HealthCalculator.calculateWaterLiters(weightKg: 74), closeTo(2.59, 0.001));
      expect(HealthCalculator.calculateWaterLiters(weightKg: null), isNull);
      expect(HealthCalculator.calculateWaterLiters(weightKg: 0), isNull);
    });

    // TC15
    test('TC15: computeAll returns 4 populated HealthMetricResult items for complete profile', () {
      final results = HealthCalculator.computeAll(
        heightCm: 176,
        weightKg: 74,
        age: 29,
        gender: 'Male',
      );
      expect(results.length, 4);
      expect(results.every((r) => r.hasAllInputs), isTrue);
      expect(results[0].formattedValue, '23.9');
      expect(results[1].formattedValue, '1700 kcal');
      expect(results[2].formattedValue, '2040 kcal');
      expect(results[3].formattedValue, '2.59 L');
    });

    // TC16
    test('TC16: computeAll returns fallback dashes when profile inputs are missing', () {
      final results = HealthCalculator.computeAll(
        heightCm: null,
        weightKg: null,
        age: null,
        gender: null,
      );
      expect(results.length, 4);
      expect(results.every((r) => !r.hasAllInputs), isTrue);
      expect(results.every((r) => r.formattedValue == '—'), isTrue);
    });
  });

  group('WorkoutRestCalculator', () {
    const bwChest = Exercise(
      id: 'chest_pushup',
      name: 'Standard Push-Up',
      muscleGroup: 'Chest',
      exerciseType: 'Bodyweight',
      equipment: 'Bodyweight',
      gifAssetPath: 'assets/gifs/push_up.gif',
      instructions: 'Push up',
      defaultDurationSec: 30,
    );
    const barbellChest = Exercise(
      id: 'chest_bench_press',
      name: 'Barbell Bench Press',
      muscleGroup: 'Chest',
      exerciseType: 'Gym',
      equipment: 'Barbell',
      gifAssetPath: 'assets/gifs/push_up.gif',
      instructions: 'Bench press',
      defaultDurationSec: 45,
    );
    const legsSquat = Exercise(
      id: 'legs_squat',
      name: 'Barbell Back Squat',
      muscleGroup: 'Legs',
      exerciseType: 'Gym',
      equipment: 'Barbell',
      gifAssetPath: 'assets/gifs/jumping_jacks.gif',
      instructions: 'Squat',
      defaultDurationSec: 60,
    );

    // TC17
    test('TC17: calculateRestBetweenExercises returns empty list for 0 or 1 exercise', () {
      expect(WorkoutRestCalculator.calculateRestBetweenExercises([]), isEmpty);
      expect(WorkoutRestCalculator.calculateRestBetweenExercises([bwChest]), isEmpty);
    });

    // TC18
    test('TC18: calculateRestBetweenExercises clamps rest intervals between 45s and 90s', () {
      final rests = WorkoutRestCalculator.calculateRestBetweenExercises([
        bwChest,
        barbellChest,
        legsSquat,
      ]);
      expect(rests.length, 2);
      expect(rests[0], inInclusiveRange(45, 90));
      expect(rests[1], inInclusiveRange(45, 90));
    });

    // TC19
    test('TC19: calculateRestBetweenExercises adds 15s for consecutive same muscle group', () {
      // bwChest -> bwChest: base 45 + 15 (same muscle) = 60
      final sameMuscle = WorkoutRestCalculator.calculateRestBetweenExercises([bwChest, bwChest]);
      expect(sameMuscle, [60]);
    });

    // TC20
    test('TC20: calculateRestBetweenExercises adds 15s for duration >= 45s and compound muscle', () {
      // barbellChest (Barbell +15, dur 45 +15) -> legsSquat = 45 + 15 + 15 = 75
      final rests = WorkoutRestCalculator.calculateRestBetweenExercises([barbellChest, legsSquat]);
      expect(rests, [75]);
    });

    // TC21
    test('TC21: totalSeconds sums exercise durations and rest intervals', () {
      final rests = [60, 75];
      final total = WorkoutRestCalculator.totalSeconds([bwChest, barbellChest, legsSquat], rests);
      // 30 + 45 + 60 + 60 + 75 = 270
      expect(total, 270);
    });

    // TC22
    test('TC22: formatDuration formats seconds, exact minutes, and mixed durations', () {
      expect(WorkoutRestCalculator.formatDuration(45), '45s');
      expect(WorkoutRestCalculator.formatDuration(120), '2m');
      expect(WorkoutRestCalculator.formatDuration(90), '1m 30s');
    });
  });

  group('UserModel', () {
    // TC23
    test('TC23: UserModel parses JSON and detects admin vs user role', () {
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

    // TC24
    test('TC24: UserModel.initials handles single-word and blank names', () {
      const single = UserModel(id: 1, email: 'a@b.c', fullName: 'Minh', role: 'USER');
      const blank = UserModel(id: 2, email: 'b@b.c', fullName: '   ', role: 'USER');
      expect(single.initials, 'M');
      expect(blank.initials, 'HF');
    });

    // TC25
    test('TC25: UserModel.fromJson auto-computes dailyWaterTargetMl from weightKg', () {
      final user = UserModel.fromJson({
        'id': 3,
        'email': 'u@hydrofit.com',
        'fullName': 'Test User',
        'weightKg': 80,
        'role': 'USER',
      });
      expect(user.dailyWaterTargetMl, 2800);
    });

    // TC26
    test('TC26: UserModel toJson and fromJson round-trip preserves all fields', () {
      const original = UserModel(
        id: 10,
        email: 'pro@hydrofit.com',
        fullName: 'Nguyen Van A',
        phone: '0909123456',
        fitnessGoal: 'Fat Loss',
        membershipTier: 'VIP',
        heightCm: 172.0,
        weightKg: 68.0,
        age: 24,
        gender: 'Male',
        dailyWaterTargetMl: 2380,
        role: 'USER',
        active: true,
      );
      final restored = UserModel.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.email, original.email);
      expect(restored.fullName, original.fullName);
      expect(restored.dailyWaterTargetMl, 2380);
      expect(restored.fitnessGoal, 'Fat Loss');
    });

    // TC27
    test('TC27: UserModel.copyWith updates targeted fields only', () {
      const base = UserModel(
        id: 5,
        email: 'base@hydrofit.com',
        fullName: 'Base User',
        role: 'USER',
        dailyWaterTargetMl: 2000,
      );
      final updated = base.copyWith(fullName: 'Updated User', dailyWaterTargetMl: 2500);
      expect(updated.fullName, 'Updated User');
      expect(updated.dailyWaterTargetMl, 2500);
      expect(updated.email, 'base@hydrofit.com');
    });
  });

  group('Exercise & Meal Models', () {
    // TC28
    test('TC28: Exercise.fromJson parses full exercise payload', () {
      final ex = Exercise.fromJson({
        'id': 12,
        'code': 'chest_dip',
        'name': 'Chest Dip',
        'muscleGroup': 'Chest',
        'exerciseType': 'Bodyweight',
        'equipment': 'Bodyweight',
        'imageUrl': 'assets/gifs/push_up.gif',
        'youtubeUrl': 'https://youtube.com/watch?v=123',
        'instructions': 'Lower body and press up.',
        'defaultDurationSec': 45,
        'caloriesPerMin': 7.5,
      });
      expect(ex.dbId, 12);
      expect(ex.id, 'chest_dip');
      expect(ex.defaultDurationSec, 45);
      expect(ex.caloriesPerMin, 7.5);
    });

    // TC29
    test('TC29: Exercise.fromJson applies fallback defaults when fields are absent', () {
      final ex = Exercise.fromJson({'id': 7, 'name': 'Custom Move'});
      expect(ex.id, '7');
      expect(ex.muscleGroup, 'Full Body');
      expect(ex.exerciseType, 'Gym');
      expect(ex.equipment, 'Bodyweight');
      expect(ex.defaultDurationSec, 30);
    });

    // TC30
    test('TC30: Exercise.toJson omits id when dbId is null and maps gifAssetPath to imageUrl', () {
      const ex = Exercise(
        id: 'core_plank',
        name: 'Plank',
        muscleGroup: 'Core',
        exerciseType: 'Bodyweight',
        equipment: 'Bodyweight',
        gifAssetPath: 'assets/gifs/superman.gif',
        instructions: 'Hold plank',
      );
      final map = ex.toJson();
      expect(map.containsKey('id'), isFalse);
      expect(map['code'], 'core_plank');
      expect(map['imageUrl'], 'assets/gifs/superman.gif');
    });

    // TC31
    test('TC31: Meal model stores nutrition metadata and expert source', () {
      const meal = Meal(
        id: 'meal_1',
        name: 'Oatmeal',
        calories: 420,
        description: 'Healthy breakfast',
        ingredients: ['Oats', 'Blueberries'],
        category: 'Breakfast',
        sourceName: 'Harvard T.H. Chan',
        sourceUrl: 'https://nutritionsource.hsph.harvard.edu/',
      );
      expect(meal.calories, 420);
      expect(meal.ingredients.length, 2);
      expect(meal.category, 'Breakfast');
    });
  });

  group('ScheduleItem & WaterHistory Models', () {
    // TC32
    test('TC32: ScheduleItem preserves exercise order and restSecondsList via toMap/fromMap', () {
      final item = ScheduleItem(
        id: 10,
        dayOfWeek: 1,
        timeHour: 7,
        timeMinute: 30,
        title: 'Upper + Lower Mix',
        createdAt: 1000,
        exerciseIds: ['chest_pushup', 'chest_bench_press', 'legs_squat'],
        restSecondsList: [60, 75],
      );
      final restored = ScheduleItem.fromMap(item.toMap());
      expect(restored.exerciseIds, ['chest_pushup', 'chest_bench_press', 'legs_squat']);
      expect(restored.restSecondsList, [60, 75]);
    });

    // TC33
    test('TC33: WaterHistoryEntry.fromJson detects WORKOUT_REST vs NORMAL context', () {
      final restSip = WaterHistoryEntry.fromJson({
        'id': 1,
        'userId': 2,
        'amountMl': 150,
        'drinkContext': 'workout_rest',
        'dailyTargetMl': 2500,
      });
      final normalDrink = WaterHistoryEntry.fromJson({
        'id': 2,
        'userId': 2,
        'amountMl': 350,
        'drinkContext': 'NORMAL',
      });
      expect(restSip.isWorkoutRest, isTrue);
      expect(normalDrink.isWorkoutRest, isFalse);
    });

    // TC34
    test('TC34: WaterHistoryEntry.fromJson parses ISO recordedAt timestamp', () {
      final entry = WaterHistoryEntry.fromJson({
        'id': 3,
        'userId': 1,
        'amountMl': 200,
        'drinkContext': 'WORKOUT_REST',
        'recordedAt': '2026-12-15T07:30:00Z',
        'exerciseName': 'Push-Up',
      });
      expect(entry.exerciseName, 'Push-Up');
      expect(entry.recordedAt.year, 2026);
    });

    // TC35
    test('TC35: WaterSummary.fromJson parses totals and nested WaterHistoryEntry list', () {
      final summary = WaterSummary.fromJson({
        'todayTotalMl': 1800,
        'dailyTargetMl': 2500,
        'remainingMl': 700,
        'exceededMl': 0,
        'targetReached': false,
        'records': [
          {'id': 1, 'userId': 1, 'amountMl': 300, 'drinkContext': 'NORMAL'},
          {'id': 2, 'userId': 1, 'amountMl': 150, 'drinkContext': 'WORKOUT_REST'},
        ],
      });
      expect(summary.todayTotalMl, 1800);
      expect(summary.remainingMl, 700);
      expect(summary.targetReached, isFalse);
      expect(summary.records.length, 2);
    });

    // TC36
    test('TC36: WaterSummary.fromJson handles empty records safely', () {
      final summary = WaterSummary.fromJson({});
      expect(summary.todayTotalMl, 0);
      expect(summary.dailyTargetMl, 2000);
      expect(summary.records, isEmpty);
    });
  });

  group('DailyGoalHistory Models', () {
    // TC37
    test('TC37: DailyGoalEntry.dayShortName maps 1..7 to MON..SUN and fallback DAY', () {
      DailyGoalEntry makeDay(int day) => DailyGoalEntry(
            id: 1,
            userId: 1,
            weekStartDate: '2026-12-14',
            dayOfWeek: day,
            goalDate: '2026-12-14',
            goalTitle: 'Test',
            targetDurationMin: 30,
            targetExercises: 4,
            completedExercises: 0,
            intensityLevel: 'MEDIUM',
            status: 'PLANNED',
            adherencePercent: 0,
          );

      expect(makeDay(1).dayShortName, 'MON');
      expect(makeDay(3).dayShortName, 'WED');
      expect(makeDay(7).dayShortName, 'SUN');
      expect(makeDay(99).dayShortName, 'DAY');
    });

    // TC38
    test('TC38: DailyGoalEntry.fromJson parses status and adherencePercent', () {
      final goal = DailyGoalEntry.fromJson({
        'id': 5,
        'userId': 2,
        'weekStartDate': '2026-12-14',
        'dayOfWeek': 2,
        'goalDate': '2026-12-15',
        'goalTitle': 'Chest + Back',
        'targetDurationMin': 40,
        'targetExercises': 4,
        'completedExercises': 2,
        'intensityLevel': 'HIGH',
        'status': 'PARTIAL',
        'adherencePercent': 50,
      });
      expect(goal.status, 'PARTIAL');
      expect(goal.adherencePercent, 50);
      expect(goal.intensityLevel, 'HIGH');
    });

    // TC39
    test('TC39: WeeklyGoalSummary.fromJson parses weekly summary and goals list', () {
      final summary = WeeklyGoalSummary.fromJson({
        'weekStartDate': '2026-12-14',
        'totalGoals': 3,
        'completedGoals': 1,
        'partialGoals': 1,
        'missedGoals': 0,
        'plannedGoals': 1,
        'weeklyAdherencePercent': 50,
        'goals': [
          {'id': 1, 'goalTitle': 'Push Day', 'status': 'COMPLETED', 'adherencePercent': 100},
        ],
      });
      expect(summary.totalGoals, 3);
      expect(summary.completedGoals, 1);
      expect(summary.goals.length, 1);
      expect(summary.goals.first.goalTitle, 'Push Day');
    });

    // TC40
    test('TC40: WeekOverview.fromJson parses intensity counts and totalDurationMin', () {
      final overview = WeekOverview.fromJson({
        'weekStartDate': '2026-12-14',
        'weekEndDate': '2026-12-20',
        'totalSessions': 5,
        'completedSessions': 4,
        'partialSessions': 1,
        'missedSessions': 0,
        'plannedSessions': 0,
        'weeklyAdherencePercent': 90,
        'highIntensityCount': 2,
        'mediumIntensityCount': 2,
        'lowIntensityCount': 1,
        'totalDurationMin': 180,
      });
      expect(overview.totalSessions, 5);
      expect(overview.weeklyAdherencePercent, 90);
      expect(overview.highIntensityCount, 2);
      expect(overview.totalDurationMin, 180);
    });
  });
}
