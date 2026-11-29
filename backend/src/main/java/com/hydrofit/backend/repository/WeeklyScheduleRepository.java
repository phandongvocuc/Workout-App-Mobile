package com.hydrofit.backend.repository;

import com.hydrofit.backend.model.WeeklySchedule;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface WeeklyScheduleRepository extends JpaRepository<WeeklySchedule, Long> {
    List<WeeklySchedule> findByUserIdOrderByDayOfWeekAscTimeHourAscTimeMinuteAscIdAsc(Long userId);
    List<WeeklySchedule> findByAdminIdOrderByDayOfWeekAscTimeHourAscTimeMinuteAscIdAsc(Long adminId);
}
