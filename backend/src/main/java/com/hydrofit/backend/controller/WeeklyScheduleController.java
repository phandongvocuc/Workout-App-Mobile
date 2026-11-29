package com.hydrofit.backend.controller;

import com.hydrofit.backend.dto.DomainDtos.BatchWeeklyScheduleRequest;
import com.hydrofit.backend.dto.DomainDtos.CompleteSessionRequest;
import com.hydrofit.backend.dto.DomainDtos.DailyGoalDto;
import com.hydrofit.backend.dto.DomainDtos.WeeklyScheduleDto;
import com.hydrofit.backend.dto.DomainDtos.WeeklyScheduleRequest;
import com.hydrofit.backend.model.DailyGoalHistory;
import com.hydrofit.backend.model.ExerciseEntity;
import com.hydrofit.backend.model.WeeklySchedule;
import com.hydrofit.backend.model.WeeklyScheduleExercise;
import com.hydrofit.backend.repository.DailyGoalHistoryRepository;
import com.hydrofit.backend.repository.ExerciseRepository;
import com.hydrofit.backend.repository.WeeklyScheduleRepository;
import com.hydrofit.backend.service.SessionService;
import jakarta.transaction.Transactional;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.DayOfWeek;
import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.TemporalAdjusters;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/weekly-schedules")
public class WeeklyScheduleController {

    private final WeeklyScheduleRepository scheduleRepository;
    private final ExerciseRepository exerciseRepository;
    private final DailyGoalHistoryRepository goalRepository;
    private final SessionService sessionService;

    public WeeklyScheduleController(
            WeeklyScheduleRepository scheduleRepository,
            ExerciseRepository exerciseRepository,
            DailyGoalHistoryRepository goalRepository,
            SessionService sessionService
    ) {
        this.scheduleRepository = scheduleRepository;
        this.exerciseRepository = exerciseRepository;
        this.goalRepository = goalRepository;
        this.sessionService = sessionService;
    }

    @GetMapping
    public ResponseEntity<?> listMySchedule(
            @RequestHeader(value = "Authorization", required = false) String authHeader
    ) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Authentication required."));
        }

        List<WeeklySchedule> rows = SessionService.ROLE_ADMIN.equals(session.role())
                ? scheduleRepository.findByAdminIdOrderByDayOfWeekAscTimeHourAscTimeMinuteAscIdAsc(session.userId())
                : scheduleRepository.findByUserIdOrderByDayOfWeekAscTimeHourAscTimeMinuteAscIdAsc(session.userId());

        return ResponseEntity.ok(rows.stream().map(WeeklyScheduleDto::fromEntity).toList());
    }

    @PostMapping
    @Transactional
    public ResponseEntity<?> createSchedule(
            @RequestHeader(value = "Authorization", required = false) String authHeader,
            @Valid @RequestBody WeeklyScheduleRequest request
    ) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Authentication required."));
        }

        WeeklySchedule saved = createSingleSchedule(session, request);
        return ResponseEntity.status(HttpStatus.CREATED).body(WeeklyScheduleDto.fromEntity(saved));
    }

    @PostMapping("/batch")
    @Transactional
    public ResponseEntity<?> createBatchSchedules(
            @RequestHeader(value = "Authorization", required = false) String authHeader,
            @Valid @RequestBody BatchWeeklyScheduleRequest request
    ) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Authentication required."));
        }
        if (request.daysOfWeek() == null || request.daysOfWeek().isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Select at least one day."));
        }

        List<WeeklyScheduleDto> created = new ArrayList<>();
        for (Integer day : request.daysOfWeek().stream().distinct().sorted().toList()) {
            if (day < 1 || day > 7) continue;
            WeeklyScheduleRequest single = new WeeklyScheduleRequest(
                    day,
                    request.timeHour(),
                    request.timeMinute(),
                    request.title(),
                    request.description(),
                    request.exerciseIds(),
                    request.restSecondsList()
            );
            created.add(WeeklyScheduleDto.fromEntity(createSingleSchedule(session, single)));
        }
        return ResponseEntity.status(HttpStatus.CREATED).body(created);
    }

    @PutMapping("/{id}")
    @Transactional
    public ResponseEntity<?> updateSchedule(
            @RequestHeader(value = "Authorization", required = false) String authHeader,
            @PathVariable Long id,
            @Valid @RequestBody WeeklyScheduleRequest request
    ) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Authentication required."));
        }

        WeeklySchedule existing = scheduleRepository.findById(id).orElse(null);
        if (existing == null) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Schedule not found."));
        }
        if (!isOwner(session, existing)) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Access denied."));
        }

        existing.setDayOfWeek(request.dayOfWeek());
        existing.setTimeHour(request.timeHour());
        existing.setTimeMinute(request.timeMinute());
        existing.setTitle(request.title().trim());
        existing.setDescription(blankToNull(request.description()));
        existing.setUpdatedAt(Instant.now());

        existing.getExercises().clear();
        attachOrderedExercises(existing, request.exerciseIds(), request.restSecondsList());

        WeeklySchedule saved = scheduleRepository.save(existing);
        syncCurrentWeekGoal(session, saved);
        return ResponseEntity.ok(WeeklyScheduleDto.fromEntity(saved));
    }

    @DeleteMapping("/{id}")
    @Transactional
    public ResponseEntity<?> deleteSchedule(
            @RequestHeader(value = "Authorization", required = false) String authHeader,
            @PathVariable Long id
    ) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Authentication required."));
        }

        WeeklySchedule existing = scheduleRepository.findById(id).orElse(null);
        if (existing == null) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Schedule not found."));
        }
        if (!isOwner(session, existing)) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Access denied."));
        }

        LocalDate thisMonday = LocalDate.now().with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
        goalRepository.findByWeeklyScheduleIdAndWeekStartDate(id, thisMonday).ifPresent(goal -> {
            if ("PLANNED".equalsIgnoreCase(goal.getStatus())) {
                goalRepository.delete(goal);
            } else {
                goal.setWeeklyScheduleId(null);
                goalRepository.save(goal);
            }
        });

        scheduleRepository.delete(existing);
        return ResponseEntity.ok(Map.of("message", "Schedule deleted."));
    }

    @PostMapping("/{id}/complete-progress")
    @Transactional
    public ResponseEntity<?> recordSessionProgress(
            @RequestHeader(value = "Authorization", required = false) String authHeader,
            @PathVariable Long id,
            @RequestBody CompleteSessionRequest request
    ) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Authentication required."));
        }

        WeeklySchedule schedule = scheduleRepository.findById(id).orElse(null);
        if (schedule == null) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Schedule not found."));
        }
        if (!isOwner(session, schedule)) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Access denied."));
        }

        DailyGoalHistory goal = syncCurrentWeekGoal(session, schedule);
        int targetEx = request.totalExercises() != null && request.totalExercises() > 0
                ? request.totalExercises()
                : Math.max(1, goal.getTargetExercises());
        int completedEx = request.completedExercises() != null
                ? Math.min(targetEx, request.completedExercises())
                : targetEx;
        int adherence = (int) Math.round((completedEx * 100.0) / targetEx);
        String status = completedEx >= targetEx ? "COMPLETED" : (completedEx > 0 ? "PARTIAL" : "PLANNED");

        goal.setTargetExercises(targetEx);
        goal.setCompletedExercises(completedEx);
        goal.setAdherencePercent(adherence);
        goal.setStatus(status);
        goal.setUpdatedAt(Instant.now());

        DailyGoalHistory savedGoal = goalRepository.save(goal);
        return ResponseEntity.ok(DailyGoalDto.fromEntity(savedGoal));
    }

    private WeeklySchedule createSingleSchedule(SessionService.SessionInfo session, WeeklyScheduleRequest request) {
        WeeklySchedule s = new WeeklySchedule();
        if (SessionService.ROLE_ADMIN.equals(session.role())) {
            s.setAdminId(session.userId());
        } else {
            s.setUserId(session.userId());
        }
        s.setDayOfWeek(request.dayOfWeek());
        s.setTimeHour(request.timeHour());
        s.setTimeMinute(request.timeMinute());
        s.setTitle(request.title().trim());
        s.setDescription(blankToNull(request.description()));
        s.setCreatedAt(Instant.now());
        s.setUpdatedAt(Instant.now());

        attachOrderedExercises(s, request.exerciseIds(), request.restSecondsList());
        WeeklySchedule saved = scheduleRepository.save(s);
        syncCurrentWeekGoal(session, saved);
        return saved;
    }

    private void attachOrderedExercises(
            WeeklySchedule schedule,
            List<String> exerciseCodes,
            List<Integer> restSecondsList
    ) {
        if (exerciseCodes == null || exerciseCodes.isEmpty()) return;

        for (int i = 0; i < exerciseCodes.size(); i++) {
            String code = exerciseCodes.get(i);
            ExerciseEntity ex = exerciseRepository.findByCodeIgnoreCase(code).orElse(null);
            if (ex == null) continue;

            WeeklyScheduleExercise link = new WeeklyScheduleExercise();
            link.setWeeklySchedule(schedule);
            link.setExerciseId(ex.getId());
            link.setExerciseCode(ex.getCode());
            link.setSortOrder(i + 1);
            int restAfter = (restSecondsList != null && i < restSecondsList.size())
                    ? restSecondsList.get(i)
                    : (i < exerciseCodes.size() - 1 ? 60 : 0);
            link.setRestSecondsAfter(restAfter);
            schedule.getExercises().add(link);
        }
    }

    private DailyGoalHistory syncCurrentWeekGoal(SessionService.SessionInfo session, WeeklySchedule schedule) {
        LocalDate thisMonday = LocalDate.now().with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
        DailyGoalHistory goal = goalRepository
                .findByWeeklyScheduleIdAndWeekStartDate(schedule.getId(), thisMonday)
                .orElseGet(DailyGoalHistory::new);

        if (SessionService.ROLE_ADMIN.equals(session.role())) {
            goal.setAdminId(session.userId());
            goal.setUserId(null);
        } else {
            goal.setUserId(session.userId());
            goal.setAdminId(null);
        }

        int exCount = Math.max(1, schedule.getExercises().size());
        int estMinutes = Math.max(15, exCount * 8);
        String intensity = exCount >= 5 ? "HIGH" : (exCount >= 3 ? "MEDIUM" : "LOW");

        goal.setWeeklyScheduleId(schedule.getId());
        goal.setWeekStartDate(thisMonday);
        goal.setDayOfWeek(schedule.getDayOfWeek());
        goal.setGoalDate(thisMonday.plusDays(schedule.getDayOfWeek() - 1L));
        goal.setGoalTitle(schedule.getTitle());
        goal.setTargetDurationMin(estMinutes);
        goal.setTargetExercises(exCount);
        if (goal.getId() == null) {
            goal.setCompletedExercises(0);
            goal.setStatus("PLANNED");
            goal.setAdherencePercent(0);
            goal.setCreatedAt(Instant.now());
        }
        goal.setIntensityLevel(intensity);
        goal.setNotes(schedule.getDescription());
        goal.setUpdatedAt(Instant.now());
        return goalRepository.save(goal);
    }

    private boolean isOwner(SessionService.SessionInfo session, WeeklySchedule s) {
        if (SessionService.ROLE_ADMIN.equals(session.role())) {
            return s.getAdminId() != null && s.getAdminId().equals(session.userId());
        }
        return s.getUserId() != null && s.getUserId().equals(session.userId());
    }

    private static String blankToNull(String value) {
        return (value == null || value.isBlank()) ? null : value.trim();
    }
}
