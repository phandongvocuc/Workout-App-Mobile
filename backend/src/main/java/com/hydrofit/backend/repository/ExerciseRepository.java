package com.hydrofit.backend.repository;

import com.hydrofit.backend.model.ExerciseEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface ExerciseRepository extends JpaRepository<ExerciseEntity, Long> {
    Optional<ExerciseEntity> findByCodeIgnoreCase(String code);
    boolean existsByCodeIgnoreCase(String code);
    List<ExerciseEntity> findAllByOrderByIdAsc();
}
