package com.edusynapse.repository;

import com.edusynapse.entity.AttendanceNotification;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface AttendanceNotificationRepository
        extends JpaRepository<AttendanceNotification, Long> {

    boolean existsByAttendanceIdAndChannel(Long attendanceId, String channel);

    List<AttendanceNotification> findAllByOrderByCreatedAtDesc();
}