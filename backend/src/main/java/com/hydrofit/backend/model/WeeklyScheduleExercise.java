package com.hydrofit.backend.model;

import jakarta.persistence.*;

@Entity
@Table(name = "weekly_schedule_exercise")
public class WeeklyScheduleExercise {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "weekly_schedule_id", nullable = false)
    private WeeklySchedule weeklySchedule;

    @Column(name = "exercise_id", nullable = false)
    private Long exerciseId;

    @Column(name = "exercise_code", nullable = false, length = 100)
    private String exerciseCode;

    @Column(name = "sort_order", nullable = false)
    private Integer sortOrder;

    @Column(name = "rest_seconds_after", nullable = false)
    private Integer restSecondsAfter = 0;

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public WeeklySchedule getWeeklySchedule() { return weeklySchedule; }
    public void setWeeklySchedule(WeeklySchedule weeklySchedule) { this.weeklySchedule = weeklySchedule; }

    public Long getExerciseId() { return exerciseId; }
    public void setExerciseId(Long exerciseId) { this.exerciseId = exerciseId; }

    public String getExerciseCode() { return exerciseCode; }
    public void setExerciseCode(String exerciseCode) { this.exerciseCode = exerciseCode; }

    public Integer getSortOrder() { return sortOrder; }
    public void setSortOrder(Integer sortOrder) { this.sortOrder = sortOrder; }

    public Integer getRestSecondsAfter() { return restSecondsAfter; }
    public void setRestSecondsAfter(Integer restSecondsAfter) { this.restSecondsAfter = restSecondsAfter; }
}
