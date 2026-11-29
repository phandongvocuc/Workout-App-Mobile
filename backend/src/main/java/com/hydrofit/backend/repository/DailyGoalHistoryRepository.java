package com.hydrofit.backend.repository;

import com.hydrofit.backend.model.DailyGoalHistory;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

public interface DailyGoalHistoryRepository extends JpaRepository<DailyGoalHistory, Long> {
    List<DailyGoalHistory> findByUserIdOrderByWeekStartDateDescDayOfWeekAscIdAsc(Long userId);
    List<DailyGoalHistory> findByUserIdAndWeekStartDateOrderByDayOfWeekAscIdAsc(
            Long userId,
            LocalDate weekStartDate
    );
    List<DailyGoalHistory> findByAdminIdOrderByWeekStartDateDescDayOfWeekAscIdAsc(Long adminId);
    List<DailyGoalHistory> findByAdminIdAndWeekStartDateOrderByDayOfWeekAscIdAsc(
            Long adminId,
            LocalDate weekStartDate
    );
    Optional<DailyGoalHistory> findByWeeklyScheduleIdAndWeekStartDate(
            Long weeklyScheduleId,
            LocalDate weekStartDate
    );
    void deleteByWeeklyScheduleIdAndGoalDateGreaterThanEqual(Long weeklyScheduleId, LocalDate fromDate);
}
