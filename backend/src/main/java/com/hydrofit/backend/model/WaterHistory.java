package com.hydrofit.backend.model;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "water_history")
public class WaterHistory {

    public static final String CONTEXT_WORKOUT_REST = "WORKOUT_REST";
    public static final String CONTEXT_NORMAL = "NORMAL";

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "user_id")
    private Long userId;

    @Column(name = "admin_id")
    private Long adminId;

    @Column(name = "amount_ml", nullable = false)
    private Integer amountMl;

    @Column(name = "drink_context", nullable = false, length = 30)
    private String drinkContext = CONTEXT_NORMAL;

    @Column(name = "daily_target_ml", nullable = false)
    private Integer dailyTargetMl = 2000;

    @Column(name = "exercise_name", length = 150)
    private String exerciseName;

    @Column(length = 255)
    private String note;

    @Column(name = "recorded_at", nullable = false, updatable = false)
    private Instant recordedAt = Instant.now();

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getUserId() { return userId; }
    public void setUserId(Long userId) { this.userId = userId; }

    public Long getAdminId() { return adminId; }
    public void setAdminId(Long adminId) { this.adminId = adminId; }

    public Integer getAmountMl() { return amountMl; }
    public void setAmountMl(Integer amountMl) { this.amountMl = amountMl; }

    public String getDrinkContext() { return drinkContext; }
    public void setDrinkContext(String drinkContext) { this.drinkContext = drinkContext; }

    public Integer getDailyTargetMl() { return dailyTargetMl; }
    public void setDailyTargetMl(Integer dailyTargetMl) { this.dailyTargetMl = dailyTargetMl; }

    public String getExerciseName() { return exerciseName; }
    public void setExerciseName(String exerciseName) { this.exerciseName = exerciseName; }

    public String getNote() { return note; }
    public void setNote(String note) { this.note = note; }

    public Instant getRecordedAt() { return recordedAt; }
    public void setRecordedAt(Instant recordedAt) { this.recordedAt = recordedAt; }
}
