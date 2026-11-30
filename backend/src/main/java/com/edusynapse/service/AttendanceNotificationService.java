
package com.edusynapse.service;

import com.edusynapse.entity.Attendance;
import com.edusynapse.entity.AttendanceNotification;
import com.edusynapse.entity.Student;
import com.edusynapse.repository.AttendanceNotificationRepository;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.client.RestClient;

import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;

@Service
public class AttendanceNotificationService {

    private final AttendanceNotificationRepository notifications;
    private final JavaMailSender mailSender;
    private final RestClient restClient;

    @Value("${spring.mail.username:}")
    private String mailUsername;

    @Value("${spring.mail.password:}")
    private String mailPassword;

    @Value("${twilio.account-sid:}")
    private String accountSid;

    @Value("${twilio.auth-token:}")
    private String authToken;

    @Value("${twilio.phone-number:}")
    private String twilioPhoneNumber;

    public AttendanceNotificationService(
            AttendanceNotificationRepository notifications,
            JavaMailSender mailSender) {
        this.notifications = notifications;
        this.mailSender = mailSender;
        this.restClient = RestClient.create();
    }

    @Transactional
    public void notifyAbsent(Attendance attendance) {

        Student student = attendance.getStudent();

        String message = "Attendance Alert: "
                + student.getName()
                + " was marked ABSENT on "
                + attendance.getAttendanceDate() + ".";

        sendEmail(attendance, student, message);
        sendSms(attendance, student, message);
    }

    private void sendEmail(
            Attendance attendance,
            Student student,
            String message) {

        String recipient = student.getGuardianEmail();

        if (recipient == null || recipient.isBlank()
                || mailUsername.isBlank() || mailPassword.isBlank()) {
            saveStatus(attendance, student, "EMAIL",
                    recipient, "SKIPPED", message);
            return;
        }

        if (notifications.existsByAttendanceIdAndChannel(
                attendance.getId(), "EMAIL")) {
            return;
        }

        AttendanceNotification notification =
                createNotification(attendance, student,
                        "EMAIL", recipient, message);

        try {
            SimpleMailMessage email = new SimpleMailMessage();
            email.setFrom(mailUsername);
            email.setTo(recipient);
            email.setSubject("Student Absence Alert");
            email.setText(message);

            mailSender.send(email);

            notification.setStatus("SENT");

        } catch (Exception ex) {
            notification.setStatus("FAILED");
            notification.setMessage(message + " Error: " + ex.getMessage());
        }

        notifications.save(notification);
    }

    private void sendSms(
            Attendance attendance,
            Student student,
            String message) {

        String recipient = student.getGuardianPhone();

        if (recipient == null || recipient.isBlank()
                || accountSid.isBlank()
                || authToken.isBlank()
                || twilioPhoneNumber.isBlank()) {
            saveStatus(attendance, student, "SMS",
                    recipient, "SKIPPED", message);
            return;
        }

        if (notifications.existsByAttendanceIdAndChannel(
                attendance.getId(), "SMS")) {
            return;
        }

        AttendanceNotification notification =
                createNotification(attendance, student,
                        "SMS", recipient, message);

        try {
            MultiValueMap<String, String> form =
                    new LinkedMultiValueMap<>();

            form.add("To", recipient);
            form.add("From", twilioPhoneNumber);
            form.add("Body", message);

            restClient.post()
                    .uri("https://api.twilio.com/2010-04-01/Accounts/"
                            + accountSid + "/Messages.json")
                    .headers(headers ->
                            headers.setBasicAuth(accountSid, authToken))
                    .contentType(MediaType.APPLICATION_FORM_URLENCODED)
                    .body(form)
                    .retrieve()
                    .toBodilessEntity();

            notification.setStatus("SENT");

        } catch (Exception ex) {
            notification.setStatus("FAILED");
            notification.setMessage(message + " Error: " + ex.getMessage());
        }

        notifications.save(notification);
    }

    private AttendanceNotification createNotification(
            Attendance attendance,
            Student student,
            String channel,
            String recipient,
            String message) {

        AttendanceNotification notification =
                new AttendanceNotification();

        notification.setAttendance(attendance);
        notification.setStudent(student);
        notification.setChannel(channel);
        notification.setRecipient(recipient);
        notification.setMessage(message);
        notification.setStatus("PENDING");

        return notification;
    }

    private void saveStatus(
            Attendance attendance,
            Student student,
            String channel,
            String recipient,
            String status,
            String message) {

        if (notifications.existsByAttendanceIdAndChannel(
                attendance.getId(), channel)) {
            return;
        }

        AttendanceNotification notification =
                createNotification(attendance, student,
                        channel, recipient, message);

        notification.setStatus(status);
        notifications.save(notification);
    }
}
