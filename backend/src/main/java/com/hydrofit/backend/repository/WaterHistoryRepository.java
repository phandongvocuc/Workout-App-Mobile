package com.hydrofit.backend.repository;

import com.hydrofit.backend.model.WaterHistory;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.Instant;
import java.util.List;

public interface WaterHistoryRepository extends JpaRepository<WaterHistory, Long> {
    List<WaterHistory> findByUserIdOrderByRecordedAtDescIdDesc(Long userId);
    List<WaterHistory> findByUserIdAndRecordedAtBetweenOrderByRecordedAtDescIdDesc(
            Long userId,
            Instant start,
            Instant end
    );
    List<WaterHistory> findByAdminIdOrderByRecordedAtDescIdDesc(Long adminId);
    List<WaterHistory> findByAdminIdAndRecordedAtBetweenOrderByRecordedAtDescIdDesc(
            Long adminId,
            Instant start,
            Instant end
    );
}
