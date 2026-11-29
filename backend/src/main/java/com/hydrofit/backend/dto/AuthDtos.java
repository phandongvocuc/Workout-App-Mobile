package com.hydrofit.backend.dto;

import com.hydrofit.backend.model.Admin;
import com.hydrofit.backend.model.AppUser;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;

import java.time.Instant;

public class AuthDtos {

    public record LoginRequest(
            @NotBlank @Email String email,
            @NotBlank String password
    ) {}

    public record RegisterRequest(
            @NotBlank @Email String email,
            @NotBlank String password,
            @NotBlank String fullName,
            String phone,
            String fitnessGoal,
            Double heightCm,
            Double weightKg,
            Integer age,
            String gender
    ) {}

    public record UserDto(
            Long id,
            String email,
            String fullName,
            String phone,
            String fitnessGoal,
            String membershipTier,
            Double heightCm,
            Double weightKg,
            Integer age,
            String gender,
            Integer dailyWaterTargetMl,
            String role,
            boolean active,
            Instant createdAt
    ) {
        public static UserDto fromEntity(AppUser u) {
            return new UserDto(
                    u.getId(),
                    u.getEmail(),
                    u.getFullName(),
                    u.getPhone(),
                    u.getFitnessGoal(),
                    u.getMembershipTier(),
                    u.getHeightCm(),
                    u.getWeightKg(),
                    u.getAge(),
                    u.getGender(),
                    u.getDailyWaterTargetMl(),
                    u.getRole(),
                    u.isActive(),
                    u.getCreatedAt()
            );
        }

        public static UserDto fromAdminEntity(Admin a) {
            return new UserDto(
                    a.getId(),
                    a.getEmail(),
                    a.getFullName(),
                    a.getPhone(),
                    a.getDepartment(),
                    "Admin (" + a.getRole() + ")",
                    a.getHeightCm(),
                    a.getWeightKg(),
                    a.getAge(),
                    a.getGender(),
                    a.getDailyWaterTargetMl() != null ? a.getDailyWaterTargetMl() : 2000,
                    "ADMIN",
                    a.isActive(),
                    a.getCreatedAt()
            );
        }

        public static UserDto adminProfile(String email) {
            return new UserDto(
                    0L,
                    email,
                    "HydroFit Administrator",
                    null,
                    "System Administration",
                    "Admin",
                    null,
                    null,
                    null,
                    null,
                    2000,
                    "ADMIN",
                    true,
                    Instant.now()
            );
        }
    }

    public record LoginResponse(
            String token,
            String role,
            UserDto user
    ) {}

    public record AdminUserRequest(
            @NotBlank @Email String email,
            String password,
            @NotBlank String fullName,
            String phone,
            String fitnessGoal,
            String membershipTier,
            Double heightCm,
            Double weightKg,
            Integer age,
            String gender,
            Integer dailyWaterTargetMl,
            Boolean active
    ) {}

    public record UpdateProfileRequest(
            @NotBlank String fullName,
            String phone,
            String fitnessGoal,
            Double heightCm,
            Double weightKg,
            Integer age,
            String gender,
            Integer dailyWaterTargetMl,
            String password
    ) {}
}
