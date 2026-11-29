package com.hydrofit.backend.controller;

import com.hydrofit.backend.dto.DomainDtos.WaterHistoryDto;
import com.hydrofit.backend.dto.DomainDtos.WaterLogRequest;
import com.hydrofit.backend.dto.DomainDtos.WaterSummaryResponse;
import com.hydrofit.backend.model.Admin;
import com.hydrofit.backend.model.AppUser;
import com.hydrofit.backend.model.WaterHistory;
import com.hydrofit.backend.repository.AdminRepository;
import com.hydrofit.backend.repository.AppUserRepository;
import com.hydrofit.backend.repository.WaterHistoryRepository;
import com.hydrofit.backend.service.SessionService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/water-history")
public class WaterHistoryController {

    private final WaterHistoryRepository waterHistoryRepository;
    private final AppUserRepository userRepository;
    private final AdminRepository adminRepository;
    private final SessionService sessionService;

    public WaterHistoryController(
            WaterHistoryRepository waterHistoryRepository,
            AppUserRepository userRepository,
            AdminRepository adminRepository,
            SessionService sessionService
    ) {
        this.waterHistoryRepository = waterHistoryRepository;
        this.userRepository = userRepository;
        this.adminRepository = adminRepository;
        this.sessionService = sessionService;
    }

    @GetMapping
    public ResponseEntity<?> getMyWaterHistory(
            @RequestHeader(value = "Authorization", required = false) String authHeader,
            @RequestParam(required = false) String date
    ) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Authentication required."));
        }

        boolean isAdmin = SessionService.ROLE_ADMIN.equals(session.role());
        int dailyTargetMl = resolveDailyTarget(session);

        LocalDate filterDate = (date != null && !date.isBlank())
                ? LocalDate.parse(date.trim())
                : LocalDate.now();
        ZoneId zone = ZoneId.systemDefault();
        Instant dayStart = filterDate.atStartOfDay(zone).toInstant();
        Instant dayEnd = filterDate.plusDays(1).atStartOfDay(zone).toInstant();

        List<WaterHistory> todayRecords = isAdmin
                ? waterHistoryRepository.findByAdminIdAndRecordedAtBetweenOrderByRecordedAtDescIdDesc(
                        session.userId(), dayStart, dayEnd)
                : waterHistoryRepository.findByUserIdAndRecordedAtBetweenOrderByRecordedAtDescIdDesc(
                        session.userId(), dayStart, dayEnd);
        int todayTotal = todayRecords.stream().mapToInt(WaterHistory::getAmountMl).sum();

        List<WaterHistoryDto> allRecords = (isAdmin
                ? waterHistoryRepository.findByAdminIdOrderByRecordedAtDescIdDesc(session.userId())
                : waterHistoryRepository.findByUserIdOrderByRecordedAtDescIdDesc(session.userId()))
                .stream()
                .map(WaterHistoryDto::fromEntity)
                .toList();

        int remaining = Math.max(0, dailyTargetMl - todayTotal);
        int exceeded = Math.max(0, todayTotal - dailyTargetMl);

        return ResponseEntity.ok(new WaterSummaryResponse(
                todayTotal,
                dailyTargetMl,
                remaining,
                exceeded,
                todayTotal >= dailyTargetMl,
                allRecords
        ));
    }

    @PostMapping
    public ResponseEntity<?> logWaterIntake(
            @RequestHeader(value = "Authorization", required = false) String authHeader,
            @Valid @RequestBody WaterLogRequest request
    ) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Authentication required."));
        }

        String context = request.drinkContext().trim().toUpperCase();
        if (!WaterHistory.CONTEXT_WORKOUT_REST.equals(context) && !WaterHistory.CONTEXT_NORMAL.equals(context)) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", "drinkContext must be WORKOUT_REST or NORMAL."));
        }

        int amount = request.amountMl();
        if (WaterHistory.CONTEXT_WORKOUT_REST.equals(context) && (amount < 100 || amount > 200)) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", "During workout rest breaks, water intake must be between 100 and 200 mL to avoid cramps."));
        }
        if (WaterHistory.CONTEXT_NORMAL.equals(context) && (amount < 300 || amount > 500)) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", "Normal daily water intake should be between 300 and 500 mL."));
        }

        int dailyTargetMl = resolveDailyTarget(session);
        boolean isAdmin = SessionService.ROLE_ADMIN.equals(session.role());

        WaterHistory entry = new WaterHistory();
        if (isAdmin) {
            entry.setAdminId(session.userId());
        } else {
            entry.setUserId(session.userId());
        }
        entry.setAmountMl(amount);
        entry.setDrinkContext(context);
        entry.setDailyTargetMl(dailyTargetMl);
        entry.setExerciseName(blankToNull(request.exerciseName()));
        entry.setNote(blankToNull(request.note()));
        entry.setRecordedAt(Instant.now());

        WaterHistory saved = waterHistoryRepository.save(entry);
        return ResponseEntity.status(HttpStatus.CREATED).body(WaterHistoryDto.fromEntity(saved));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<?> deleteWaterLog(
            @RequestHeader(value = "Authorization", required = false) String authHeader,
            @PathVariable Long id
    ) {
        SessionService.SessionInfo session = sessionService.getSession(authHeader);
        if (session == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Authentication required."));
        }

        WaterHistory entry = waterHistoryRepository.findById(id).orElse(null);
        if (entry == null) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Record not found."));
        }
        boolean owns = SessionService.ROLE_ADMIN.equals(session.role())
                ? (entry.getAdminId() != null && entry.getAdminId().equals(session.userId()))
                : (entry.getUserId() != null && entry.getUserId().equals(session.userId()));
        if (!owns) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Access denied."));
        }

        waterHistoryRepository.deleteById(id);
        return ResponseEntity.ok(Map.of("message", "Water log deleted."));
    }

    private int resolveDailyTarget(SessionService.SessionInfo session) {
        if (SessionService.ROLE_ADMIN.equals(session.role())) {
            Admin admin = adminRepository.findById(session.userId()).orElse(null);
            if (admin != null && admin.getDailyWaterTargetMl() != null) {
                return admin.getDailyWaterTargetMl();
            }
            return 2000;
        }
        AppUser user = userRepository.findById(session.userId()).orElse(null);
        if (user != null && user.getDailyWaterTargetMl() != null) {
            return user.getDailyWaterTargetMl();
        }
        return 2000;
    }

    private static String blankToNull(String value) {
        return (value == null || value.isBlank()) ? null : value.trim();
    }
}
