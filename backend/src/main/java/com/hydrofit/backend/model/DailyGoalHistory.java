package com.hydrofit.backend.model;

import jakarta.persistence.*;
import java.time.Instant;
import java.time.LocalDate;

@Entity
@Table(name = "daily_goal_history")
public class DailyGoalHistory {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "user_id")
    private Long userId;

    @Column(name = "admin_id")
    private Long adminId;

    @Column(name = "weekly_schedule_id")
    private Long weeklyScheduleId;

    @Column(name = "week_start_date", nullable = false)
    private LocalDate weekStartDate;

    @Column(name = "day_of_week", nullable = false)
    private Integer dayOfWeek; // 1 = Monday .. 7 = Sunday

    @Column(name = "goal_date", nullable = false)
    private LocalDate goalDate;

    @Column(name = "goal_title", nullable = false, length = 150)
    private String goalTitle;

    @Column(name = "target_duration_min", nullable = false)
    private Integer targetDurationMin = 45;

    @Column(name = "target_exercises", nullable = false)
    private Integer targetExercises = 5;

    @Column(name = "completed_exercises", nullable = false)
    private Integer completedExercises = 0;

    @Column(name = "intensity_level", nullable = false, length = 30)
    private String intensityLevel = "MEDIUM"; // LOW, MEDIUM, HIGH

    @Column(nullable = false, length = 20)
    private String status = "PLANNED"; // PLANNED, COMPLETED, PARTIAL, MISSED

    @Column(name = "adherence_percent", nullable = false)
    private Integer adherencePercent = 0;

    @Column(length = 300)
    private String notes;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt = Instant.now();

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt = Instant.now();

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getUserId() { return userId; }
    public void setUserId(Long userId) { this.userId = userId; }

    public Long getAdminId() { return adminId; }
    public void setAdminId(Long adminId) { this.adminId = adminId; }

    public Long getWeeklyScheduleId() { return weeklyScheduleId; }
    public void setWeeklyScheduleId(Long weeklyScheduleId) { this.weeklyScheduleId = weeklyScheduleId; }

    public LocalDate getWeekStartDate() { return weekStartDate; }
    public void setWeekStartDate(LocalDate weekStartDate) { this.weekStartDate = weekStartDate; }

    public Integer getDayOfWeek() { return dayOfWeek; }
    public void setDayOfWeek(Integer dayOfWeek) { this.dayOfWeek = dayOfWeek; }

    public LocalDate getGoalDate() { return goalDate; }
    public void setGoalDate(LocalDate goalDate) { this.goalDate = goalDate; }

    public String getGoalTitle() { return goalTitle; }
    public void setGoalTitle(String goalTitle) { this.goalTitle = goalTitle; }

    public Integer getTargetDurationMin() { return targetDurationMin; }
    public void setTargetDurationMin(Integer targetDurationMin) { this.targetDurationMin = targetDurationMin; }

    public Integer getTargetExercises() { return targetExercises; }
    public void setTargetExercises(Integer targetExercises) { this.targetExercises = targetExercises; }

    public Integer getCompletedExercises() { return completedExercises; }
    public void setCompletedExercises(Integer completedExercises) { this.completedExercises = completedExercises; }

    public String getIntensityLevel() { return intensityLevel; }
    public void setIntensityLevel(String intensityLevel) { this.intensityLevel = intensityLevel; }

    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public Integer getAdherencePercent() { return adherencePercent; }
    public void setAdherencePercent(Integer adherencePercent) { this.adherencePercent = adherencePercent; }

    public String getNotes() { return notes; }
    public void setNotes(String notes) { this.notes = notes; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }

    public Instant getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(Instant updatedAt) { this.updatedAt = updatedAt; }
}
