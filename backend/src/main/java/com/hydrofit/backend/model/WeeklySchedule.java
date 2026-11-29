package com.hydrofit.backend.model;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "weekly_schedule")
public class WeeklySchedule {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "user_id")
    private Long userId;

    @Column(name = "admin_id")
    private Long adminId;

    @Column(name = "day_of_week", nullable = false)
    private Integer dayOfWeek; // 1=Mon .. 7=Sun

    @Column(name = "time_hour", nullable = false)
    private Integer timeHour;

    @Column(name = "time_minute", nullable = false)
    private Integer timeMinute;

    @Column(nullable = false, length = 150)
    private String title;

    @Column(length = 400)
    private String description;

    @OneToMany(mappedBy = "weeklySchedule", cascade = CascadeType.ALL, orphanRemoval = true, fetch = FetchType.EAGER)
    @OrderBy("sortOrder ASC")
    private List<WeeklyScheduleExercise> exercises = new ArrayList<>();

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

    public Integer getDayOfWeek() { return dayOfWeek; }
    public void setDayOfWeek(Integer dayOfWeek) { this.dayOfWeek = dayOfWeek; }

    public Integer getTimeHour() { return timeHour; }
    public void setTimeHour(Integer timeHour) { this.timeHour = timeHour; }

    public Integer getTimeMinute() { return timeMinute; }
    public void setTimeMinute(Integer timeMinute) { this.timeMinute = timeMinute; }

    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }

    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }

    public List<WeeklyScheduleExercise> getExercises() { return exercises; }
    public void setExercises(List<WeeklyScheduleExercise> exercises) { this.exercises = exercises; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }

    public Instant getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(Instant updatedAt) { this.updatedAt = updatedAt; }
}
