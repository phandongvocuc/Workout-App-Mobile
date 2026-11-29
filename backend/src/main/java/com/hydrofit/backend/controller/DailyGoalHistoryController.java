package com.hydrofit.backend.controller;

import com.hydrofit.backend.dto.DomainDtos.DailyGoalDto;
import com.hydrofit.backend.dto.DomainDtos.DailyGoalRequest;
import com.hydrofit.backend.dto.DomainDtos.WeekOverviewDto;
import com.hydrofit.backend.dto.DomainDtos.WeeklyGoalSummaryResponse;
import com.hydrofit.backend.model.DailyGoalHistory;
import com.hydrofit.backend.repository.DailyGoalHistoryRepository;
import com.hydrofit.backend.service.SessionService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.DayOfWeek;
import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.TemporalAdjusters;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/daily-goals")
public class DailyGoalHistoryController {

    private final DailyGoalHistoryRepository goalRepository;
    private final SessionService sessionService;

    public DailyGoalHistoryController(
            DailyGoalHistoryRepository goalRepository,
            SessionService sessionService
    ) {
        this.goalRepository = goalRepository;
        this.sessionService = sessionService;
    }

    @GetMapping
    public ResponseEntity<?> listWeeklyGoals(
            @RequestHeader(value = "Authorization", required = false) String authHeader,
            @RequestParam(required = false) String weekStart
    ) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Authentication required."));
        }

        boolean isAdmin = SessionService.ROLE_ADMIN.equals(session.role());
        LocalDate today = LocalDate.now();
        LocalDate currentMonday = today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
        LocalDate weekStartDate = (weekStart != null && !weekStart.isBlank())
                ? LocalDate.parse(weekStart.trim()).with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY))
                : currentMonday;

        List<DailyGoalHistory> weekGoals = isAdmin
                ? goalRepository.findByAdminIdAndWeekStartDateOrderByDayOfWeekAscIdAsc(session.userId(), weekStartDate)
                : goalRepository.findByUserIdAndWeekStartDateOrderByDayOfWeekAscIdAsc(session.userId(), weekStartDate);

        // If viewing the current week, show goals from previous days up to today (current day)
        // (or all if user also checks upcoming days in the current week; filter <= today if needed)
        List<DailyGoalHistory> displayGoals = weekGoals.stream()
                .filter(g -> !g.getGoalDate().isAfter(today))
                .toList();

        int total = displayGoals.size();
        int completed = (int) displayGoals.stream().filter(g -> "COMPLETED".equalsIgnoreCase(g.getStatus())).count();
        int partial = (int) displayGoals.stream().filter(g -> "PARTIAL".equalsIgnoreCase(g.getStatus())).count();
        int missed = (int) displayGoals.stream().filter(g -> "MISSED".equalsIgnoreCase(g.getStatus())).count();
        int planned = (int) displayGoals.stream().filter(g -> "PLANNED".equalsIgnoreCase(g.getStatus())).count();
        int avgAdherence = total == 0
                ? 0
                : (int) Math.round(displayGoals.stream().mapToInt(DailyGoalHistory::getAdherencePercent).average().orElse(0));

        return ResponseEntity.ok(new WeeklyGoalSummaryResponse(
                weekStartDate,
                total,
                completed,
                partial,
                missed,
                planned,
                avgAdherence,
                displayGoals.stream().map(DailyGoalDto::fromEntity).toList()
        ));
    }

    @GetMapping("/all")
    public ResponseEntity<?> listAllGoals(
            @RequestHeader(value = "Authorization", required = false) String authHeader
    ) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Authentication required."));
        }
        boolean isAdmin = SessionService.ROLE_ADMIN.equals(session.role());
        LocalDate today = LocalDate.now();
        List<DailyGoalHistory> all = isAdmin
                ? goalRepository.findByAdminIdOrderByWeekStartDateDescDayOfWeekAscIdAsc(session.userId())
                : goalRepository.findByUserIdOrderByWeekStartDateDescDayOfWeekAscIdAsc(session.userId());

        List<DailyGoalDto> list = all.stream()
                .filter(g -> !g.getGoalDate().isAfter(today))
                .map(DailyGoalDto::fromEntity)
                .toList();
        return ResponseEntity.ok(list);
    }

    @GetMapping("/weeks")
    public ResponseEntity<?> listWeeksOverview(
            @RequestHeader(value = "Authorization", required = false) String authHeader
    ) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Authentication required."));
        }

        boolean isAdmin = SessionService.ROLE_ADMIN.equals(session.role());
        LocalDate today = LocalDate.now();
        List<DailyGoalHistory> all = (isAdmin
                ? goalRepository.findByAdminIdOrderByWeekStartDateDescDayOfWeekAscIdAsc(session.userId())
                : goalRepository.findByUserIdOrderByWeekStartDateDescDayOfWeekAscIdAsc(session.userId()))
                .stream()
                .filter(g -> !g.getGoalDate().isAfter(today))
                .toList();

        Map<LocalDate, List<DailyGoalHistory>> byWeek = new LinkedHashMap<>();
        for (DailyGoalHistory g : all) {
            byWeek.computeIfAbsent(g.getWeekStartDate(), k -> new java.util.ArrayList<>()).add(g);
        }

        List<WeekOverviewDto> weeks = byWeek.entrySet().stream().map(entry -> {
            LocalDate start = entry.getKey();
            List<DailyGoalHistory> items = entry.getValue();
            int total = items.size();
            int completed = (int) items.stream().filter(g -> "COMPLETED".equalsIgnoreCase(g.getStatus())).count();
            int partial = (int) items.stream().filter(g -> "PARTIAL".equalsIgnoreCase(g.getStatus())).count();
            int missed = (int) items.stream().filter(g -> "MISSED".equalsIgnoreCase(g.getStatus())).count();
            int planned = (int) items.stream().filter(g -> "PLANNED".equalsIgnoreCase(g.getStatus())).count();
            int adherence = total == 0 ? 0 : (int) Math.round(items.stream().mapToInt(DailyGoalHistory::getAdherencePercent).average().orElse(0));
            int highCount = (int) items.stream().filter(g -> "HIGH".equalsIgnoreCase(g.getIntensityLevel())).count();
            int medCount = (int) items.stream().filter(g -> "MEDIUM".equalsIgnoreCase(g.getIntensityLevel())).count();
            int lowCount = (int) items.stream().filter(g -> "LOW".equalsIgnoreCase(g.getIntensityLevel())).count();
            int totalMin = items.stream().mapToInt(DailyGoalHistory::getTargetDurationMin).sum();

            return new WeekOverviewDto(
                    start,
                    start.plusDays(6),
                    total,
                    completed,
                    partial,
                    missed,
                    planned,
                    adherence,
                    highCount,
                    medCount,
                    lowCount,
                    totalMin
            );
        }).toList();

        return ResponseEntity.ok(weeks);
    }

    @PutMapping("/{id}")
    public ResponseEntity<?> updateGoal(
            @RequestHeader(value = "Authorization", required = false) String authHeader,
            @PathVariable Long id,
            @Valid @RequestBody DailyGoalRequest request
    ) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Authentication required."));
        }

        DailyGoalHistory existing = goalRepository.findById(id).orElse(null);
        if (existing == null) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Daily goal not found."));
        }
        boolean owns = SessionService.ROLE_ADMIN.equals(session.role())
                ? (existing.getAdminId() != null && existing.getAdminId().equals(session.userId()))
                : (existing.getUserId() != null && existing.getUserId().equals(session.userId()));
        if (!owns) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Access denied."));
        }

        int targetEx = request.targetExercises() != null ? request.targetExercises() : existing.getTargetExercises();
        int completedEx = request.completedExercises() != null ? request.completedExercises() : existing.getCompletedExercises();
        String status = normalizeStatus(request.status() != null ? request.status() : existing.getStatus(), completedEx, targetEx);
        int adherence = request.adherencePercent() != null
                ? request.adherencePercent()
                : computeAdherence(status, completedEx, targetEx);

        existing.setGoalTitle(request.goalTitle().trim());
        if (request.targetDurationMin() != null) {
            existing.setTargetDurationMin(request.targetDurationMin());
        }
        existing.setTargetExercises(targetEx);
        existing.setCompletedExercises(completedEx);
        if (request.intensityLevel() != null) {
            existing.setIntensityLevel(normalizeIntensity(request.intensityLevel()));
        }
        existing.setStatus(status);
        existing.setAdherencePercent(adherence);
        existing.setNotes(blankToNull(request.notes()));
        existing.setUpdatedAt(Instant.now());

        DailyGoalHistory saved = goalRepository.save(existing);
        return ResponseEntity.ok(DailyGoalDto.fromEntity(saved));
    }

    private static String normalizeIntensity(String intensity) {
        if (intensity == null || intensity.isBlank()) return "MEDIUM";
        String upper = intensity.trim().toUpperCase();
        return switch (upper) {
            case "LOW", "MEDIUM", "HIGH" -> upper;
            default -> "MEDIUM";
        };
    }

    private static String normalizeStatus(String status, int completedEx, int targetEx) {
        if (status != null && !status.isBlank()) {
            String upper = status.trim().toUpperCase();
            if (List.of("PLANNED", "COMPLETED", "PARTIAL", "MISSED").contains(upper)) {
                return upper;
            }
        }
        if (completedEx >= targetEx && targetEx > 0) return "COMPLETED";
        if (completedEx > 0) return "PARTIAL";
        return "PLANNED";
    }

    private static int computeAdherence(String status, int completedEx, int targetEx) {
        if ("COMPLETED".equals(status)) return 100;
        if ("MISSED".equals(status)) return 0;
        if (targetEx > 0 && completedEx > 0) {
            return Math.min(100, (int) Math.round((completedEx * 100.0) / targetEx));
        }
        return "PARTIAL".equals(status) ? 50 : 0;
    }

    private static String blankToNull(String value) {
        return (value == null || value.isBlank()) ? null : value.trim();
    }
}
