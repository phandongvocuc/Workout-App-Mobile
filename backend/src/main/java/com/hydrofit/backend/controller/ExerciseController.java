package com.hydrofit.backend.controller;

import com.hydrofit.backend.dto.DomainDtos.ExerciseDto;
import com.hydrofit.backend.dto.DomainDtos.ExerciseRequest;
import com.hydrofit.backend.model.ExerciseEntity;
import com.hydrofit.backend.repository.ExerciseRepository;
import com.hydrofit.backend.service.SessionService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.time.Instant;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;

@RestController
public class ExerciseController {

    private final ExerciseRepository exerciseRepository;
    private final SessionService sessionService;

    public ExerciseController(ExerciseRepository exerciseRepository, SessionService sessionService) {
        this.exerciseRepository = exerciseRepository;
        this.sessionService = sessionService;
    }

    private ResponseEntity<?> requireAdmin(String authHeader) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Authentication required."));
        }
        if (!SessionService.ROLE_ADMIN.equals(session.role())) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("message", "Only Admin accounts can modify exercises."));
        }
        return null;
    }

    // Read-only endpoint for members & admins
    @GetMapping("/api/exercises")
    public ResponseEntity<List<ExerciseDto>> listExercises(
            @RequestParam(required = false) String muscleGroup,
            @RequestParam(required = false) String equipment
    ) {
        List<ExerciseDto> list = exerciseRepository.findAllByOrderByIdAsc()
                .stream()
                .filter(ex -> muscleGroup == null || muscleGroup.isBlank() || "All".equalsIgnoreCase(muscleGroup)
                        || ex.getMuscleGroup().equalsIgnoreCase(muscleGroup.trim()))
                .filter(ex -> equipment == null || equipment.isBlank() || "All".equalsIgnoreCase(equipment)
                        || ex.getEquipment().equalsIgnoreCase(equipment.trim()))
                .map(ExerciseDto::fromEntity)
                .toList();
        return ResponseEntity.ok(list);
    }

    @GetMapping("/api/exercises/{id}")
    public ResponseEntity<?> getExercise(@PathVariable Long id) {
        return exerciseRepository.findById(id)
                .<ResponseEntity<?>>map(ex -> ResponseEntity.ok(ExerciseDto.fromEntity(ex)))
                .orElseGet(() -> ResponseEntity.status(HttpStatus.NOT_FOUND)
                        .body(Map.of("message", "Exercise not found.")));
    }

    // Admin CRUD endpoints
    @PostMapping("/api/admin/exercises")
    public ResponseEntity<?> createExercise(
            @RequestHeader(value = "Authorization", required = false) String authHeader,
            @Valid @RequestBody ExerciseRequest request
    ) {
        ResponseEntity<?> authError = requireAdmin(authHeader);
        if (authError != null) return authError;
        SessionService.SessionInfo session = sessionService.getSession(authHeader);

        String code = (request.code() == null || request.code().isBlank())
                ? slugify(request.muscleGroup() + "_" + request.name()) + "_" + UUID.randomUUID().toString().substring(0, 4)
                : request.code().trim().toLowerCase(Locale.ROOT);

        if (exerciseRepository.existsByCodeIgnoreCase(code)) {
            return ResponseEntity.status(HttpStatus.CONFLICT)
                    .body(Map.of("message", "An exercise with code '" + code + "' already exists."));
        }

        ExerciseEntity ex = new ExerciseEntity();
        ex.setCode(code);
        ex.setName(request.name().trim());
        ex.setMuscleGroup(request.muscleGroup().trim());
        ex.setExerciseType(request.exerciseType().trim());
        ex.setEquipment(request.equipment().trim());
        ex.setImageUrl(request.imageUrl().trim());
        ex.setYoutubeUrl(blankToNull(request.youtubeUrl()));
        ex.setInstructions(request.instructions().trim());
        ex.setDefaultDurationSec(request.defaultDurationSec() != null ? request.defaultDurationSec() : 30);
        ex.setCaloriesPerMin(request.caloriesPerMin() != null ? request.caloriesPerMin() : 6.5);
        ex.setCreatedByAdminId(session != null && session.userId() > 0 ? session.userId() : 1L);
        ex.setCreatedAt(Instant.now());
        ex.setUpdatedAt(Instant.now());

        ExerciseEntity saved = exerciseRepository.save(ex);
        return ResponseEntity.status(HttpStatus.CREATED).body(ExerciseDto.fromEntity(saved));
    }

    @PutMapping("/api/admin/exercises/{id}")
    public ResponseEntity<?> updateExercise(
            @RequestHeader(value = "Authorization", required = false) String authHeader,
            @PathVariable Long id,
            @Valid @RequestBody ExerciseRequest request
    ) {
        ResponseEntity<?> authError = requireAdmin(authHeader);
        if (authError != null) return authError;

        ExerciseEntity existing = exerciseRepository.findById(id).orElse(null);
        if (existing == null) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(Map.of("message", "Exercise not found."));
        }

        if (request.code() != null && !request.code().isBlank()) {
            String newCode = request.code().trim().toLowerCase(Locale.ROOT);
            if (!existing.getCode().equalsIgnoreCase(newCode) && exerciseRepository.existsByCodeIgnoreCase(newCode)) {
                return ResponseEntity.status(HttpStatus.CONFLICT)
                        .body(Map.of("message", "Another exercise already uses this code."));
            }
            existing.setCode(newCode);
        }

        existing.setName(request.name().trim());
        existing.setMuscleGroup(request.muscleGroup().trim());
        existing.setExerciseType(request.exerciseType().trim());
        existing.setEquipment(request.equipment().trim());
        existing.setImageUrl(request.imageUrl().trim());
        existing.setYoutubeUrl(blankToNull(request.youtubeUrl()));
        existing.setInstructions(request.instructions().trim());
        if (request.defaultDurationSec() != null) {
            existing.setDefaultDurationSec(request.defaultDurationSec());
        }
        if (request.caloriesPerMin() != null) {
            existing.setCaloriesPerMin(request.caloriesPerMin());
        }
        existing.setUpdatedAt(Instant.now());

        ExerciseEntity saved = exerciseRepository.save(existing);
        return ResponseEntity.ok(ExerciseDto.fromEntity(saved));
    }

    @DeleteMapping("/api/admin/exercises/{id}")
    public ResponseEntity<?> deleteExercise(
            @RequestHeader(value = "Authorization", required = false) String authHeader,
            @PathVariable Long id
    ) {
        ResponseEntity<?> authError = requireAdmin(authHeader);
        if (authError != null) return authError;

        if (!exerciseRepository.existsById(id)) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(Map.of("message", "Exercise not found."));
        }
        exerciseRepository.deleteById(id);
        return ResponseEntity.ok(Map.of("message", "Exercise deleted successfully."));
    }

    @PostMapping("/api/admin/exercises/upload-image")
    public ResponseEntity<?> uploadExerciseImage(
            @RequestHeader(value = "Authorization", required = false) String authHeader,
            @RequestParam("file") MultipartFile file
    ) {
        ResponseEntity<?> authError = requireAdmin(authHeader);
        if (authError != null) return authError;

        if (file.isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Uploaded image file is empty."));
        }

        String originalName = file.getOriginalFilename() != null ? file.getOriginalFilename() : "exercise.png";
        String lower = originalName.toLowerCase(Locale.ROOT);
        String ext = ".png";
        for (String candidate : List.of(".gif", ".png", ".jpg", ".jpeg", ".webp")) {
            if (lower.endsWith(candidate)) {
                ext = candidate;
                break;
            }
        }

        try {
            Path uploadDir = Paths.get("uploads", "exercises").toAbsolutePath().normalize();
            Files.createDirectories(uploadDir);
            String filename = "ex_" + UUID.randomUUID().toString().replace("-", "").substring(0, 12) + ext;
            Path target = uploadDir.resolve(filename);
            Files.copy(file.getInputStream(), target, StandardCopyOption.REPLACE_EXISTING);

            return ResponseEntity.ok(Map.of(
                    "imageUrl", "/api/media/uploads/" + filename,
                    "localPath", target.toString()
            ));
        } catch (IOException e) {
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(Map.of("message", "Failed to save image: " + e.getMessage()));
        }
    }

    private static String blankToNull(String value) {
        return (value == null || value.isBlank()) ? null : value.trim();
    }

    private static String slugify(String input) {
        return input.toLowerCase(Locale.ROOT)
                .replaceAll("[^a-z0-9]+", "_")
                .replaceAll("^_+|_+$", "");
    }
}
