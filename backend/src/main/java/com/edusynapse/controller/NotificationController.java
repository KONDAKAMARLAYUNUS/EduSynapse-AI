package com.edusynapse.controller;

import com.edusynapse.repository.AttendanceNotificationRepository;
import org.springframework.web.bind.annotation.*;
import java.time.LocalDateTime;
import java.util.List;

@RestController
@RequestMapping("/api/notifications")
public class NotificationController {

    private final AttendanceNotificationRepository repository;

    public NotificationController(
            AttendanceNotificationRepository repository) {
        this.repository = repository;
    }

    @GetMapping
    public List<NotificationResponse> getAllNotifications() {
        return repository.findAllByOrderByCreatedAtDesc()
                .stream()
                .map(n -> new NotificationResponse(
                        n.getId(),
                        n.getAttendance().getId(),
                        n.getStudent().getId(),
                        n.getStudent().getName(),
                        n.getChannel(),
                        n.getRecipient(),
                        n.getStatus(),
                        n.getMessage(),
                        n.getCreatedAt()
                ))
                .toList();
    }

    public record NotificationResponse(
            Long id,
            Long attendanceId,
            Long studentId,
            String studentName,
            String channel,
            String recipient,
            String status,
            String message,
            LocalDateTime createdAt
    ) {}
}