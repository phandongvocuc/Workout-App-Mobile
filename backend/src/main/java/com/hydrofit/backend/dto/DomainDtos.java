package com.hydrofit.backend.dto;

import com.hydrofit.backend.model.DailyGoalHistory;
import com.hydrofit.backend.model.ExerciseEntity;
import com.hydrofit.backend.model.WaterHistory;
import com.hydrofit.backend.model.WeeklySchedule;
import com.hydrofit.backend.model.WeeklyScheduleExercise;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

public class DomainDtos {

    public record ExerciseDto(
            Long id,
            String code,
            String name,
            String muscleGroup,
            String exerciseType,
            String equipment,
            String imageUrl,
            String youtubeUrl,
            String instructions,
            Integer defaultDurationSec,
            Double caloriesPerMin,
            Long createdByAdminId,
            Instant createdAt,
            Instant updatedAt
    ) {
        public static ExerciseDto fromEntity(ExerciseEntity e) {
            return new ExerciseDto(
                    e.getId(),
                    e.getCode(),
                    e.getName(),
                    e.getMuscleGroup(),
                    e.getExerciseType(),
                    e.getEquipment(),
                    e.getImageUrl(),
                    e.getYoutubeUrl(),
                    e.getInstructions(),
                    e.getDefaultDurationSec(),
                    e.getCaloriesPerMin(),
                    e.getCreatedByAdminId(),
                    e.getCreatedAt(),
                    e.getUpdatedAt()
            );
        }
    }

    public record ExerciseRequest(
            String code,
            @NotBlank String name,
            @NotBlank String muscleGroup,
            @NotBlank String exerciseType,
            @NotBlank String equipment,
            @NotBlank String imageUrl,
            String youtubeUrl,
            @NotBlank String instructions,
            Integer defaultDurationSec,
            Double caloriesPerMin
    ) {}

    public record WeeklyScheduleDto(
            Long id,
            Long userId,
            Long adminId,
            Integer dayOfWeek,
            Integer timeHour,
            Integer timeMinute,
            String title,
            String description,
            List<String> exerciseIds,
            List<Integer> restSecondsList,
            Instant createdAt
    ) {
        public static WeeklyScheduleDto fromEntity(WeeklySchedule s) {
            List<WeeklyScheduleExercise> ordered = s.getExercises() != null ? s.getExercises() : List.of();
            List<String> codes = ordered.stream()
                    .map(WeeklyScheduleExercise::getExerciseCode)
                    .toList();
            List<Integer> rests = ordered.size() <= 1
                    ? List.of()
                    : ordered.subList(0, ordered.size() - 1).stream()
                            .map(WeeklyScheduleExercise::getRestSecondsAfter)
                            .toList();

            return new WeeklyScheduleDto(
                    s.getId(),
                    s.getUserId(),
                    s.getAdminId(),
                    s.getDayOfWeek(),
                    s.getTimeHour(),
                    s.getTimeMinute(),
                    s.getTitle(),
                    s.getDescription(),
                    codes,
                    rests,
                    s.getCreatedAt()
            );
        }
    }

    public record WeeklyScheduleRequest(
            @NotNull @Min(1) @Max(7) Integer dayOfWeek,
            @NotNull @Min(0) @Max(23) Integer timeHour,
            @NotNull @Min(0) @Max(59) Integer timeMinute,
            @NotBlank String title,
            String description,
            List<String> exerciseIds,
            List<Integer> restSecondsList
    ) {}

    public record BatchWeeklyScheduleRequest(
            @NotNull List<Integer> daysOfWeek,
            @NotNull @Min(0) @Max(23) Integer timeHour,
            @NotNull @Min(0) @Max(59) Integer timeMinute,
            @NotBlank String title,
            String description,
            List<String> exerciseIds,
            List<Integer> restSecondsList
    ) {}

    public record CompleteSessionRequest(
            @Min(0) @Max(100) Integer completedExercises,
            @Min(1) @Max(100) Integer totalExercises
    ) {}

    public record WaterHistoryDto(
            Long id,
            Long userId,
            Long adminId,
            Integer amountMl,
            String drinkContext,
            Integer dailyTargetMl,
            String exerciseName,
            String note,
            Instant recordedAt
    ) {
        public static WaterHistoryDto fromEntity(WaterHistory w) {
            return new WaterHistoryDto(
                    w.getId(),
                    w.getUserId(),
                    w.getAdminId(),
                    w.getAmountMl(),
                    w.getDrinkContext(),
                    w.getDailyTargetMl(),
                    w.getExerciseName(),
                    w.getNote(),
                    w.getRecordedAt()
            );
        }
    }

    public record WaterLogRequest(
            @NotNull @Min(50) @Max(2000) Integer amountMl,
            @NotBlank String drinkContext,
            String exerciseName,
            String note
    ) {}

    public record WaterSummaryResponse(
            int todayTotalMl,
            int dailyTargetMl,
            int remainingMl,
            int exceededMl,
            boolean targetReached,
            List<WaterHistoryDto> records
    ) {}

    public record DailyGoalDto(
            Long id,
            Long userId,
            Long adminId,
            Long weeklyScheduleId,
            LocalDate weekStartDate,
            Integer dayOfWeek,
            LocalDate goalDate,
            String goalTitle,
            Integer targetDurationMin,
            Integer targetExercises,
            Integer completedExercises,
            String intensityLevel,
            String status,
            Integer adherencePercent,
            String notes,
            Instant createdAt,
            Instant updatedAt
    ) {
        public static DailyGoalDto fromEntity(DailyGoalHistory g) {
            return new DailyGoalDto(
                    g.getId(),
                    g.getUserId(),
                    g.getAdminId(),
                    g.getWeeklyScheduleId(),
                    g.getWeekStartDate(),
                    g.getDayOfWeek(),
                    g.getGoalDate(),
                    g.getGoalTitle(),
                    g.getTargetDurationMin(),
                    g.getTargetExercises(),
                    g.getCompletedExercises(),
                    g.getIntensityLevel(),
                    g.getStatus(),
                    g.getAdherencePercent(),
                    g.getNotes(),
                    g.getCreatedAt(),
                    g.getUpdatedAt()
            );
        }
    }

    public record DailyGoalRequest(
            LocalDate weekStartDate,
            @Min(1) @Max(7) Integer dayOfWeek,
            LocalDate goalDate,
            @NotBlank String goalTitle,
            @Min(5) @Max(300) Integer targetDurationMin,
            @Min(1) @Max(50) Integer targetExercises,
            @Min(0) @Max(50) Integer completedExercises,
            String intensityLevel,
            String status,
            @Min(0) @Max(100) Integer adherencePercent,
            String notes
    ) {}

    public record WeeklyGoalSummaryResponse(
            LocalDate weekStartDate,
            int totalGoals,
            int completedGoals,
            int partialGoals,
            int missedGoals,
            int plannedGoals,
            int weeklyAdherencePercent,
            List<DailyGoalDto> goals
    ) {}

    public record WeekOverviewDto(
            LocalDate weekStartDate,
            LocalDate weekEndDate,
            int totalSessions,
            int completedSessions,
            int partialSessions,
            int missedSessions,
            int plannedSessions,
            int weeklyAdherencePercent,
            int highIntensityCount,
            int mediumIntensityCount,
            int lowIntensityCount,
            int totalDurationMin
    ) {}
}
