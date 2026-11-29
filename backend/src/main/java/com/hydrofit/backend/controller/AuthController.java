package com.hydrofit.backend.controller;

import com.hydrofit.backend.dto.AuthDtos.LoginRequest;
import com.hydrofit.backend.dto.AuthDtos.LoginResponse;
import com.hydrofit.backend.dto.AuthDtos.RegisterRequest;
import com.hydrofit.backend.dto.AuthDtos.UserDto;
import com.hydrofit.backend.model.Admin;
import com.hydrofit.backend.model.AppUser;
import com.hydrofit.backend.repository.AdminRepository;
import com.hydrofit.backend.repository.AppUserRepository;
import com.hydrofit.backend.service.SessionService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final AppUserRepository userRepository;
    private final AdminRepository adminRepository;
    private final SessionService sessionService;

    public AuthController(
            AppUserRepository userRepository,
            AdminRepository adminRepository,
            SessionService sessionService
    ) {
        this.userRepository = userRepository;
        this.adminRepository = adminRepository;
        this.sessionService = sessionService;
    }

    @GetMapping("/health")
    public ResponseEntity<?> health() {
        long userCount = userRepository.count();
        long adminCount = adminRepository.count();
        return ResponseEntity.ok(Map.of(
                "status", "UP",
                "database", "workout_app",
                "users", userCount,
                "admins", adminCount
        ));
    }

    @PostMapping("/register")
    public ResponseEntity<?> register(@Valid @RequestBody RegisterRequest request) {
        String email = request.email().trim().toLowerCase();
        if (SessionService.ADMIN_EMAIL.equalsIgnoreCase(email) || adminRepository.existsByEmailIgnoreCase(email)) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", "This email is reserved for administrators."));
        }
        if (userRepository.existsByEmailIgnoreCase(email)) {
            return ResponseEntity.status(HttpStatus.CONFLICT)
                    .body(Map.of("message", "An account with this email already exists."));
        }
        if (request.password().length() < 4) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", "Password must be at least 4 characters."));
        }

        AppUser user = new AppUser();
        user.setEmail(email);
        user.setPassword(request.password());
        user.setFullName(request.fullName().trim());
        user.setPhone(request.phone() == null || request.phone().isBlank() ? null : request.phone().trim());
        user.setFitnessGoal(
                (request.fitnessGoal() == null || request.fitnessGoal().isBlank())
                        ? "General Fitness"
                        : request.fitnessGoal().trim()
        );
        user.setMembershipTier("Standard");
        user.setHeightCm(request.heightCm());
        user.setWeightKg(request.weightKg());
        user.setAge(request.age());
        user.setGender(request.gender() == null || request.gender().isBlank() ? null : request.gender().trim());
        user.recalculateWaterTarget();
        user.setRole(SessionService.ROLE_USER);
        user.setActive(true);

        AppUser saved = userRepository.save(user);
        String token = sessionService.createSession(saved.getId(), saved.getEmail(), SessionService.ROLE_USER);
        return ResponseEntity.status(HttpStatus.CREATED).body(new LoginResponse(
                token,
                SessionService.ROLE_USER,
                UserDto.fromEntity(saved)
        ));
    }

    @PostMapping("/login")
    public ResponseEntity<?> login(@Valid @RequestBody LoginRequest request) {
        String email = request.email().trim();
        String password = request.password();

        // 1. Check PostgreSQL `admin` table first
        Admin admin = adminRepository.findByEmailIgnoreCase(email).orElse(null);
        if (admin != null) {
            if (!admin.getPassword().equals(password)) {
                return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                        .body(Map.of("message", "Invalid admin email or password."));
            }
            if (!admin.isActive()) {
                return ResponseEntity.status(HttpStatus.FORBIDDEN)
                        .body(Map.of("message", "This admin account is inactive."));
            }
            String token = sessionService.createSession(admin.getId(), admin.getEmail(), SessionService.ROLE_ADMIN);
            return ResponseEntity.ok(new LoginResponse(
                    token,
                    SessionService.ROLE_ADMIN,
                    UserDto.fromAdminEntity(admin)
            ));
        }

        // Fallback if default admin hasn't been seeded yet
        if (SessionService.ADMIN_EMAIL.equalsIgnoreCase(email)) {
            if (SessionService.ADMIN_PASSWORD.equals(password)) {
                String token = sessionService.createSession(0L, SessionService.ADMIN_EMAIL, SessionService.ROLE_ADMIN);
                return ResponseEntity.ok(new LoginResponse(
                        token,
                        SessionService.ROLE_ADMIN,
                        UserDto.adminProfile(SessionService.ADMIN_EMAIL)
                ));
            }
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Invalid admin email or password."));
        }

        // 2. Check member user in PostgreSQL `"user"` table
        AppUser user = userRepository.findByEmailIgnoreCase(email).orElse(null);
        if (user == null || !user.getPassword().equals(password)) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Invalid email or password."));
        }

        if (!user.isActive()) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("message", "Your HydroFit membership account is inactive. Please contact Admin."));
        }

        String token = sessionService.createSession(user.getId(), user.getEmail(), SessionService.ROLE_USER);
        return ResponseEntity.ok(new LoginResponse(
                token,
                SessionService.ROLE_USER,
                UserDto.fromEntity(user)
        ));
    }

    @PostMapping("/logout")
    public ResponseEntity<?> logout(@RequestHeader(value = "Authorization", required = false) String authHeader) {
        sessionService.invalidate(authHeader);
        return ResponseEntity.ok(Map.of("message", "Logged out"));
    }

    @GetMapping("/me")
    public ResponseEntity<?> me(@RequestHeader(value = "Authorization", required = false) String authHeader) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Session expired or invalid. Please log in again."));
        }
        if (SessionService.ROLE_ADMIN.equals(session.role())) {
            return adminRepository.findByEmailIgnoreCase(session.email())
                    .<ResponseEntity<?>>map(a -> ResponseEntity.ok(UserDto.fromAdminEntity(a)))
                    .orElseGet(() -> ResponseEntity.ok(UserDto.adminProfile(session.email())));
        }
        return userRepository.findById(session.userId())
                .<ResponseEntity<?>>map(user -> ResponseEntity.ok(UserDto.fromEntity(user)))
                .orElseGet(() -> ResponseEntity.status(HttpStatus.NOT_FOUND)
                        .body(Map.of("message", "User account not found.")));
    }
}
