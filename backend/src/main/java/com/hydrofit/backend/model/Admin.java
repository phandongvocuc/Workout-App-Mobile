package com.hydrofit.backend.model;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "admin")
public class Admin {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "user_id", unique = true)
    private Long userId;

    @Column(nullable = false, unique = true, length = 150)
    private String email;

    @Column(nullable = false, length = 150)
    private String password;

    @Column(name = "full_name", nullable = false, length = 120)
    private String fullName;

    @Column(length = 40)
    private String phone;

    @Column(name = "height_cm")
    private Double heightCm;

    @Column(name = "weight_kg")
    private Double weightKg;

    @Column
    private Integer age;

    @Column(length = 20)
    private String gender;

    @Column(name = "daily_water_target_ml", nullable = false)
    private Integer dailyWaterTargetMl = 2000;

    @Column(nullable = false, length = 30)
    private String role = "ADMIN";

    @Column(length = 80)
    private String department = "Exercise & Member Operations";

    @Column(name = "can_manage_exercises", nullable = false)
    private boolean canManageExercises = true;

    @Column(name = "can_manage_users", nullable = false)
    private boolean canManageUsers = true;

    @Column(nullable = false)
    private boolean active = true;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt = Instant.now();

    public void recalculateWaterTarget() {
        if (weightKg != null && weightKg > 0) {
            this.dailyWaterTargetMl = (int) Math.round(weightKg * 35.0);
        } else if (this.dailyWaterTargetMl == null || this.dailyWaterTargetMl <= 0) {
            this.dailyWaterTargetMl = 2000;
        }
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getUserId() { return userId; }
    public void setUserId(Long userId) { this.userId = userId; }

    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }

    public String getPassword() { return password; }
    public void setPassword(String password) { this.password = password; }

    public String getFullName() { return fullName; }
    public void setFullName(String fullName) { this.fullName = fullName; }

    public String getPhone() { return phone; }
    public void setPhone(String phone) { this.phone = phone; }

    public Double getHeightCm() { return heightCm; }
    public void setHeightCm(Double heightCm) { this.heightCm = heightCm; }

    public Double getWeightKg() { return weightKg; }
    public void setWeightKg(Double weightKg) { this.weightKg = weightKg; }

    public Integer getAge() { return age; }
    public void setAge(Integer age) { this.age = age; }

    public String getGender() { return gender; }
    public void setGender(String gender) { this.gender = gender; }

    public Integer getDailyWaterTargetMl() { return dailyWaterTargetMl; }
    public void setDailyWaterTargetMl(Integer dailyWaterTargetMl) { this.dailyWaterTargetMl = dailyWaterTargetMl; }

    public String getRole() { return role; }
    public void setRole(String role) { this.role = role; }

    public String getDepartment() { return department; }
    public void setDepartment(String department) { this.department = department; }

    public boolean isCanManageExercises() { return canManageExercises; }
    public void setCanManageExercises(boolean canManageExercises) { this.canManageExercises = canManageExercises; }

    public boolean isCanManageUsers() { return canManageUsers; }
    public void setCanManageUsers(boolean canManageUsers) { this.canManageUsers = canManageUsers; }

    public boolean isActive() { return active; }
    public void setActive(boolean active) { this.active = active; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }
}
